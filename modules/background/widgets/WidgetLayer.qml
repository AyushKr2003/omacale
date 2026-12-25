import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../.."
import "../../../core/WidgetGrid.js" as G
import "../../../core/ClockModel.js" as CM
import "../../../core/LyricsModel.js" as LM
import "../../../core/EditorModel.js" as E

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
  property string barPos: "left"
  property int clockMargin: Tk.padding.extraLargeIncreased
  property int barExtra: Tk.barZone - (Tk.islands ? Tk.islandPad : Math.max(Tk.padding.small, Tk.border))
  // Whether tiled windows cover the desktop.
  property bool covered: false
  // A card opens a drawer: the dashboard's notes, Settings, the session menu.
  signal drawerRequested(string name, string arg)

  readonly property bool widgetOn: DeskWidgets.on
  readonly property bool clockOn: DeskWidgets.clockOn
  readonly property bool lyricsOn: DeskWidgets.lyricsOn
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
  onWidgetOnChanged: if (!widgetOn && pickingId !== "") imagePicker.close()
  Component.onDestruction: if (pickingId !== "") DeskWidgets.picking = false

  function magnet(item, x, y, on) {
    const others = []
    for (let i = 0; i < cards.count; i++) { const c = cards.itemAt(i); if (c && c !== item) others.push({ x: c.x, y: c.y, w: c.width, h: c.height }) }
    const clk = clockDragLoader.item
    if (clk && clk !== item) others.push({ x: clk.x, y: clk.y, w: clk.width, h: clk.height })
    const lyr = lyricsDragLoader.item
    if (lyr && lyr !== item) others.push({ x: lyr.x, y: lyr.y, w: lyr.width, h: lyr.height })
    const to = G.snap({ x: x, y: y, w: item.width, h: item.height }, others, area, G.GAP * unit, on ? 7 : -1)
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
    model: root.widgetOn ? DeskWidgets.ids : []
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
      // Only over windows: the desktop itself is arranged as it looks.
      opacity: root.activeEdit && root.covered ? 0.35 : 0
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
      model: root.widgetOn ? DeskWidgets.ids : []
      DeskCard { host: root }
    }

    Loader {
      id: clockDragLoader
      active: root.editing && root.clockOn
      z: item ? item.z : 0
      sourceComponent: clockDragComponent
    }

    Component {
      id: clockDragComponent
      Item {
        id: clk
        readonly property var host: root
        readonly property bool selected: DeskWidgets.selected === "@clock"
        property real liveScale: 0
        // A dial that turns is drawn smaller in its box; the handles sit on it.
        readonly property real rim: isCookie && clkCfg.options.constantlyRotate ? width * 0.1 : Tk.px(6)
        readonly property var clkCfg: DeskWidgets.clockCfg
        readonly property bool isCookie: CM.resolveStyle(clkCfg.style) === "cookie"
        readonly property string cookieShape: CM.resolveCookieShape(clkCfg.options.shape)
        readonly property var home: CM.clockPos(
          clkCfg.x, clkCfg.y, clkCfg.position,
          root.screen.width, root.screen.height,
          width, height,
          root.clockMargin, root.barPos, root.barExtra, root.area
        )
        property bool dragging: false
        property real dragX: 0
        property real dragY: 0
        readonly property bool held: dragging || selected || liveScale > 0
        readonly property bool marked: root.activeEdit && (clkHover.hovered || held)

        width: Math.ceil(clkItem.implicitWidth)
        height: Math.ceil(clkItem.implicitHeight)
        x: dragging ? dragX : home.x
        y: dragging ? dragY : home.y
        z: dragging ? 3 : clkHover.hovered ? 1 : 0
        scale: dragging ? 1.015 : 1
        Behavior on scale { Anim { type: "fastSpatial" } }
        Behavior on x { enabled: root.settled && !clk.dragging; Anim {} }
        Behavior on y { enabled: root.settled && !clk.dragging; Anim {} }
        Component.onDestruction: if (dragging) root.lines = ({})

        DesktopClock {
          id: clkItem
          anchors.fill: parent
          covered: root.covered
        }

        Rectangle {
          visible: clk.marked && !clk.isCookie
          anchors.fill: parent
          radius: clk.clkCfg.background.enabled ? Tk.rounding.extraLarge * clk.clkCfg.scale : Tk.rounding.large
          color: "transparent"
          border.width: 2
          border.color: Qt.alpha(Colours.m3primary, clk.held ? 1 : 0.55)
        }
        MShape {
          visible: clk.marked && clk.isCookie
          anchors.centerIn: parent
          width: Math.round(parent.width * (clk.clkCfg.options.constantlyRotate ? 0.80 : 1.0))
          height: Math.round(parent.height * (clk.clkCfg.options.constantlyRotate ? 0.80 : 1.0))
          implicitSize: width
          shape: clk.cookieShape
          color: "transparent"
          strokeWidth: 2
          strokeColor: Qt.alpha(Colours.m3primary, clk.held ? 1 : 0.55)
        }

        HoverHandler { id: clkHover; enabled: root.activeEdit }
        MouseArea {
          id: clkGrip
          property point from
          property point start
          anchors.fill: parent
          enabled: root.activeEdit
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          preventStealing: true
          cursorShape: clk.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
          onPressed: m => {
            from = mapToItem(clk.parent, m.x, m.y)
            start = Qt.point(clk.x, clk.y)
          }
          onPositionChanged: m => {
            if (!(m.buttons & Qt.LeftButton)) return
            const p = mapToItem(clk.parent, m.x, m.y), dx = p.x - from.x, dy = p.y - from.y
            if (!clk.dragging && Math.hypot(dx, dy) < 4) return
            const to = root.magnet(clk, start.x + dx, start.y + dy, !(m.modifiers & Qt.ShiftModifier))
            clk.dragX = to.x
            clk.dragY = to.y
            clk.dragging = true
          }
          onReleased: {
            if (clk.dragging) {
              Config.set("background.desktopClock.x", clk.dragX)
              Config.set("background.desktopClock.y", clk.dragY)
            } else {
              DeskWidgets.selected = clk.selected ? "" : "@clock"
            }
            done()
          }
          onCanceled: done()
          function done() { clk.dragging = false; root.lines = ({}) }
        }
        EditHandle { anchors.right: parent.right; anchors.top: parent.top; anchors.margins: clk.rim; icon: "tune"; shown: clk.marked; active: clk.selected; onClicked: DeskWidgets.selected = clk.selected ? "" : "@clock" }
        EditHandle {
          property real from
          property real base
          property real span
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.margins: clk.rim
          icon: "open_in_full"
          cursorShape: Qt.SizeFDiagCursor
          shown: clk.marked
          active: clk.liveScale > 0
          onGrabbed: p => { from = p.x + p.y; base = clk.clkCfg.scale; span = clk.width + clk.height; clk.liveScale = base }
          onDragged: p => { clk.liveScale = E.snap(base * (1 + (p.x + p.y - from) / Math.max(1, span)), 0.5, 3, 0.05); Config.set("background.desktopClock.scale", clk.liveScale) }
          onDropped: clk.liveScale = 0
          onCanceled: clk.liveScale = 0
        }
      }
    }

    Loader {
      id: lyricsDragLoader
      active: root.editing && root.lyricsOn
      z: item ? item.z : 0
      sourceComponent: lyricsDragComponent
    }

    Component {
      id: lyricsDragComponent
      Item {
        id: lyr
        readonly property var host: root
        readonly property bool selected: DeskWidgets.selected === "@lyrics"
        property bool resizing: false
        readonly property var lyrCfg: DeskWidgets.lyricsCfg
        readonly property var home: LM.lyricsPos(
          CM, lyrCfg.x, lyrCfg.y, lyrCfg.position,
          root.screen.width, root.screen.height,
          width, height,
          root.clockMargin, root.barPos, root.barExtra, root.area
        )
        property bool dragging: false
        property real dragX: 0
        property real dragY: 0
        readonly property bool marked: root.activeEdit && (lyrHover.hovered || dragging || selected || resizing)

        width: Math.ceil(lyrItem.implicitWidth)
        height: Math.ceil(lyrItem.implicitHeight)
        x: dragging ? dragX : home.x
        y: dragging ? dragY : home.y
        z: dragging ? 3 : lyrHover.hovered ? 1 : 0
        scale: dragging ? 1.015 : 1
        Behavior on scale { Anim { type: "fastSpatial" } }
        Behavior on x { enabled: root.settled && !lyr.dragging; Anim {} }
        Behavior on y { enabled: root.settled && !lyr.dragging; Anim {} }
        Component.onDestruction: if (dragging) root.lines = ({})

        DesktopLyrics {
          id: lyrItem
          anchors.fill: parent
          editing: true
        }

        Rectangle {
          visible: lyr.marked
          anchors.fill: parent
          radius: Tk.rounding.large * lyrCfg.scale
          color: "transparent"
          border.width: 2
          border.color: Qt.alpha(Colours.m3primary, lyr.dragging || lyr.selected || lyr.resizing ? 1 : 0.55)
        }

        HoverHandler { id: lyrHover; enabled: root.activeEdit }
        MouseArea {
          property point from
          property point start
          anchors.fill: parent
          enabled: root.activeEdit
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          preventStealing: true
          cursorShape: lyr.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
          onPressed: m => {
            from = mapToItem(lyr.parent, m.x, m.y)
            start = Qt.point(lyr.x, lyr.y)
          }
          onPositionChanged: m => {
            if (!(m.buttons & Qt.LeftButton)) return
            const p = mapToItem(lyr.parent, m.x, m.y), dx = p.x - from.x, dy = p.y - from.y
            if (!lyr.dragging && Math.hypot(dx, dy) < 4) return
            const to = root.magnet(lyr, start.x + dx, start.y + dy, !(m.modifiers & Qt.ShiftModifier))
            lyr.dragX = to.x
            lyr.dragY = to.y
            lyr.dragging = true
          }
          onReleased: {
            if (lyr.dragging) {
              Config.set("background.desktopLyrics.x", lyr.dragX)
              Config.set("background.desktopLyrics.y", lyr.dragY)
            } else {
              DeskWidgets.selected = lyr.selected ? "" : "@lyrics"
            }
            done()
          }
          onCanceled: done()
          function done() { lyr.dragging = false; root.lines = ({}) }
        }
        EditHandle { anchors.right: parent.right; anchors.top: parent.top; anchors.margins: Tk.px(6); icon: "tune"; shown: lyr.marked; active: lyr.selected; onClicked: DeskWidgets.selected = lyr.selected ? "" : "@lyrics" }
        EditHandle {
          property real from
          property real base
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.margins: Tk.px(6)
          icon: "open_in_full"
          cursorShape: Qt.SizeHorCursor
          shown: lyr.marked
          active: lyr.resizing
          onGrabbed: p => { from = p.x; base = lyr.lyrCfg.width; lyr.resizing = true }
          onDragged: p => Config.set("background.desktopLyrics.width", E.snap(base + (p.x - from) / Tk.px(1000) * 1000, LM.MIN_WIDTH, LM.MAX_WIDTH, 20))
          onDropped: lyr.resizing = false
          onCanceled: lyr.resizing = false
        }
      }
    }

    Loader {
      id: editorLoader
      readonly property bool isWidget: DeskWidgets.selected.charAt(0) !== "@"
      readonly property Item card: DeskWidgets.selected === "@clock" ? clockDragLoader.item : DeskWidgets.selected === "@lyrics" ? lyricsDragLoader.item : picked
      readonly property Item picked: { void cards.count; for (let i = 0; i < cards.count; i++) { const c = cards.itemAt(i); if (c && c.modelData === DeskWidgets.selected) return c } return null }
      active: root.activeEdit && card !== null && !card.dragging
      z: 5
      // Clear of the row at the bottom.
      readonly property var room: Object.assign({}, root.area, { bottom: tip.y - Tk.spacing.medium })
      sourceComponent: isWidget ? widgetEditor : DeskWidgets.selected === "@clock" ? clockEditor : lyricsEditor
      Component { id: widgetEditor; WidgetEditor { card: editorLoader.picked; area: editorLoader.room } }
      Component { id: clockEditor; ClockEditor { card: clockDragLoader.item; area: editorLoader.room } }
      Component { id: lyricsEditor; LyricsEditor { card: lyricsDragLoader.item; area: editorLoader.room } }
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
        MText {
          anchors.verticalCenter: parent.verticalCenter
          text: root.widgetOn ? "Drag to move, click for options"
            : root.clockOn && root.lyricsOn ? "Drag to move"
            : root.lyricsOn ? "Drag the lyrics to move them"
            : "Drag the clock to move it"
        }
        IconTextButton { icon: "grid_view"; text: "Tidy up"; type: "tonal"; isRound: true; onClicked: DeskWidgets.tidy() }
        IconTextButton { icon: "check"; text: "Done"; isRound: true; onClicked: DeskWidgets.arrange(false) }
      }
    }
  }
}
