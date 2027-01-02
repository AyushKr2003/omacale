import QtQuick
import "../.."

// The fork's launcher tabs (ClipboardList's filter bar, ContentList's
// wallpaper folders): labels with an indicator that slides to the current
// one. Scrolls sideways when the labels don't fit; the wheel steps through
// them. The launcher owns the state: it sets `current` and listens to `picked`.
Item {
  id: root

  property var model: []              // [{ id, text }]
  property string current: ""
  signal picked(string tabId)

  readonly property int index: {
    for (let i = 0; i < model.length; i++) if (model[i].id === current) return i
    return 0
  }
  // The height doesn't depend on what is listed, so the launcher can reserve it.
  readonly property real gap: Tk.spacing.extraSmall
  readonly property real barH: Tk.px(3)
  implicitHeight: probe.implicitHeight + Tk.padding.small * 2 + gap + barH
  implicitWidth: row.implicitWidth
  // The indicator slides between tabs, not onto the first one when they appear.
  property bool settled: false
  Component.onCompleted: Qt.callLater(() => settled = true)
  onIndexChanged: reveal()

  function reveal() {
    const t = rep.itemAt(index)
    if (!t) return
    // At the start whenever the tab fits there, so the first one isn't cut.
    if (t.x + t.width <= flick.width) flick.contentX = 0
    else if (t.x < flick.contentX) flick.contentX = t.x
    else if (t.x + t.width > flick.contentX + flick.width) flick.contentX = t.x + t.width - flick.width
  }

  MText { id: probe; visible: false; text: "Ag"; font.pointSize: Tk.label.large }

  Flickable {
    id: flick
    anchors.fill: parent
    contentWidth: row.implicitWidth
    onWidthChanged: root.reveal()
    contentHeight: height
    flickableDirection: Flickable.HorizontalFlick
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentWidth > width
    clip: true

    Row {
      id: row
      spacing: Tk.spacing.small

      Repeater {
        id: rep
        model: root.model

        delegate: Item {
          id: tab
          required property var modelData
          required property int index
          readonly property bool on: root.current === modelData.id
          implicitWidth: label.implicitWidth + Tk.padding.medium * 2
          implicitHeight: label.implicitHeight + Tk.padding.small * 2
          width: implicitWidth
          height: implicitHeight

          StateLayer {
            radius: Tk.rounding.medium
            color: tab.on ? Colours.m3primary : Colours.m3onSurface
            onClicked: root.picked(tab.modelData.id)
          }
          MText {
            id: label
            anchors.centerIn: parent
            text: tab.modelData.text
            font.pointSize: Tk.label.large
            color: tab.on ? Colours.m3primary : Colours.m3onSurfaceVariant
          }
        }
      }
    }

    Rectangle {
      readonly property Item tab: { rep.count; return rep.itemAt(root.index) }
      y: row.height + root.gap
      x: tab ? tab.x : 0
      width: tab ? tab.width : 0
      height: root.barH
      radius: Tk.rounding.full
      color: Colours.m3primary
      Behavior on x { enabled: root.settled; Anim {} }
      Behavior on width { enabled: root.settled; Anim {} }
    }
  }

  // The wheel steps through the tabs, as the fork's.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    onWheel: e => {
      const d = e.angleDelta.y < 0 || e.angleDelta.x < 0 ? 1 : e.angleDelta.y > 0 || e.angleDelta.x > 0 ? -1 : 0
      const next = Math.max(0, Math.min(root.model.length - 1, root.index + d))
      if (d !== 0 && root.model.length > 0) root.picked(root.model[next].id)
    }
  }
}
