import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../.."
import "../../../core/WidgetGrid.js" as G

// The desktop widgets of one screen (the fork's Background.qml canvas and
// DesktopWidgets.qml), on the `bottom` layer with only the cards taking the
// pointer. While they are arranged it comes above the windows and takes all
// of it; the fork leaves it under them, where tiled windows hide it.
PanelWindow {
  id: root

  // What each edge keeps for the bar or the frame.
  property real zoneLeft: 0
  property real zoneRight: 0
  property real zoneTop: 0
  property real zoneBottom: 0
  // Whether tiled windows cover the desktop.
  property bool covered: false
  signal dashboardRequested(string tab)

  readonly property bool editing: DeskWidgets.editing
  readonly property bool activeEdit: editing && !DeskWidgets.picking
  readonly property bool shown: editing || !covered || !DeskWidgets.cfg.hideWithWindows
  readonly property real unit: Tk.px(1000) / 1000 * DeskWidgets.scale
  readonly property var area: {
    const g = Tk.spacing.medium
    return { left: Math.round(zoneLeft + g), top: Math.round(zoneTop + g), right: Math.round(screen.width - zoneRight - g), bottom: Math.round(screen.height - zoneBottom - g) }
  }
  property var measured: ({})
  property string pickingId: ""
  readonly property var places: G.place(DeskWidgets.entries, area, DeskWidgets.cfg.columns, DeskWidgets.cfg.position, unit, measured)
  property var lines: ({})
  // Cards only glide to a new place once they have had a first one.
  property bool settled: false
  Timer { running: true; interval: 500; onTriggered: root.settled = true }

  function setMeasured(id, m) {
    const next = Object.assign({}, measured)
    next[id] = m
    measured = next
  }
  function clearMeasured(id) {
    if (!measured.hasOwnProperty(id)) return
    const next = Object.assign({}, measured)
    delete next[id]
    measured = next
  }
  function pickFile(id, title) {
    if (DeskWidgets.picking) return
    imagePicker.title = title || "Choose image"
    pickingId = id
    DeskWidgets.picking = true
    imagePicker.open()
  }
  function finishPick(path) {
    const id = pickingId
    pickingId = ""
    if (id !== "") DeskWidgets.picking = false
    if (id && path) DeskWidgets.patch(id, { options: { path: path } })
  }
  onEditingChanged: if (!editing && pickingId !== "") imagePicker.close()
  Component.onDestruction: if (pickingId !== "") DeskWidgets.picking = false

  function magnet(card, x, y, on) {
    const others = []
    for (let i = 0; i < cards.count; i++) { const c = cards.itemAt(i); if (c && c !== card) others.push({ x: c.x, y: c.y, w: c.width, h: c.height }) }
    const to = G.snap({ x: x, y: y, w: card.width, h: card.height }, others, area, G.GAP * unit, on ? 7 : -1)
    lines = { v: to.vline, h: to.hline }
    return to
  }

  // One shared FileDialog per screen (never QtQuick.Dialogs). While open, the
  // window drops to Bottom and frees keyboard focus without closing.
  FileDialog {
    id: imagePicker
    cwd: ["Home", "Pictures"]
    title: "Choose image"
    filterLabel: "Image files"
    filters: imageSuffixes
    onAccepted: path => root.finishPick(path)
    onRejected: root.finishPick("")
    // Closed without an answer. Later: on Select the dialog goes inactive
    // before the path reaches onAccepted here.
    onActiveChanged: if (!active) Qt.callLater(() => { if (!imagePicker.active && root.pickingId !== "") root.finishPick("") })
  }

  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "omacale-widgets"
  WlrLayershell.layer: activeEdit ? WlrLayer.Top : WlrLayer.Bottom
  WlrLayershell.keyboardFocus: activeEdit ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  anchors { top: true; bottom: true; left: true; right: true }
  mask: activeEdit ? null : cardsOnly
  // The window stays open while its cards are hidden. Closing it moves them to
  // a new one when they come back, and Qt 6.12 crashes on that with the
  // resources widget's masked gauges in it.

  Region { id: cardsOnly; regions: holes.instances }
  Variants {
    id: holes
    model: DeskWidgets.ids
    Region {
      required property string modelData
      readonly property Item card: { for (let i = 0; i < cards.count; i++) { const c = cards.itemAt(i); if (c && c.modelData === modelData) return c } return null }
      x: card && root.shown ? card.x : 0
      y: card && root.shown ? card.y : 0
      width: card && root.shown ? card.width : 0
      height: card && root.shown ? card.height : 0
    }
  }

  FocusScope {
    id: canvas
    anchors.fill: parent
    focus: true
    opacity: root.shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { Anim { type: "effects" } }
    Keys.onEscapePressed: e => {
      if (editorLoader.item && editorLoader.item.typing) { e.accepted = true; return }
      if (DeskWidgets.selected !== "") DeskWidgets.selected = ""
      else DeskWidgets.arrange(false)
    }

    Rectangle {
      anchors.fill: parent
      color: Colours.m3scrim
      opacity: root.activeEdit ? 0.35 : 0
      visible: opacity > 0
      Behavior on opacity { Anim { type: "effects" } }
    }
    MouseArea {
      anchors.fill: parent
      enabled: root.activeEdit
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: m => { if (m.button === Qt.RightButton) DeskWidgets.arrange(false); else DeskWidgets.selected = "" }
    }

    // Where the dragged card has caught.
    Rectangle { visible: typeof root.lines.v === "number"; x: root.lines.v || 0; y: root.area.top; width: 1; height: root.area.bottom - root.area.top; color: Colours.m3primary }
    Rectangle { visible: typeof root.lines.h === "number"; y: root.lines.h || 0; x: root.area.left; height: 1; width: root.area.right - root.area.left; color: Colours.m3primary }

    Repeater {
      id: cards
      model: DeskWidgets.ids
      DeskCard { host: root }
    }

    Loader {
      id: editorLoader
      readonly property Item card: { void cards.count; for (let i = 0; i < cards.count; i++) { const c = cards.itemAt(i); if (c && c.modelData === DeskWidgets.selected) return c } return null }
      active: root.activeEdit && card !== null && !card.dragging
      z: 5
      // Clear of the row at the bottom.
      sourceComponent: WidgetEditor { card: parent.card; area: Object.assign({}, root.area, { bottom: tip.y - Tk.spacing.medium }) }
    }

    // What this is, and the way out.
    Rectangle {
      id: tip
      z: 4
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.area.bottom - height - Tk.padding.large
      width: hint.implicitWidth + Tk.padding.large * 2
      height: hint.implicitHeight + Tk.padding.small * 2
      radius: height / 2
      color: Colours.palette.m3surfaceContainer
      opacity: root.activeEdit ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { Anim { type: "effects" } }
      Row {
        id: hint
        anchors.centerIn: parent
        spacing: Tk.spacing.medium
        MText { anchors.verticalCenter: parent.verticalCenter; text: "Drag to move, click for options" }
        IconTextButton { icon: "grid_view"; text: "Tidy up"; type: "tonal"; isRound: true; onClicked: DeskWidgets.tidy() }
        IconTextButton { icon: "check"; text: "Done"; isRound: true; onClicked: DeskWidgets.arrange(false) }
      }
    }
  }
}
