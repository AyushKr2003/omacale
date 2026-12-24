import QtQuick
import "../../.."

// Hourly / 7-day: both names always shown, a pill sliding under the picked
// one. Not PillSwitch: that one opens only the picked name, and its pill
// would grow in on first show (its width waits for the items). Here nothing
// animates until the first frame is out.
Rectangle {
  id: root
  property var options: []        // [{ value, label, icon }]
  property var value
  signal picked(var value)

  readonly property int index: Math.max(0, options.findIndex(o => o.value === value))
  readonly property Item current: rep.count > index ? rep.itemAt(index) : null
  property bool ready: false
  Component.onCompleted: Qt.callLater(() => root.ready = true)

  implicitWidth: row.width + Tk.padding.small
  implicitHeight: Tk.px(34)
  radius: height / 2
  color: Colours.m3surfaceContainerHigh

  Rectangle {
    x: row.x + (root.current ? root.current.x : 0)
    y: row.y
    width: root.current ? root.current.width : 0
    height: row.height
    radius: height / 2
    color: Colours.m3primary
    Behavior on x { enabled: root.ready; Anim { type: "emphasizedLarge" } }
    Behavior on width { enabled: root.ready; Anim { type: "emphasizedLarge" } }
  }
  Row {
    id: row
    anchors.centerIn: parent
    height: parent.height - Tk.padding.extraSmall * 2
    spacing: Tk.spacing.extraSmall
    Repeater {
      id: rep
      model: root.options
      Item {
        id: opt
        required property var modelData
        required property int index
        readonly property bool on: root.index === index
        width: content.width + Tk.padding.medium * 2
        height: row.height
        StateLayer { radius: height / 2; color: opt.on ? Colours.m3onPrimary : Colours.m3onSurface; onClicked: root.picked(opt.modelData.value) }
        Row {
          id: content
          anchors.centerIn: parent
          spacing: Tk.spacing.small
          MIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: opt.modelData.icon
            fill: opt.on ? 1 : 0
            color: opt.on ? Colours.m3onPrimary : Colours.m3onSurfaceVariant
            Behavior on color { enabled: root.ready; CAnim {} }
          }
          MText {
            anchors.verticalCenter: parent.verticalCenter
            text: opt.modelData.label
            font.pointSize: Tk.label.medium
            weight: Font.Medium
            color: opt.on ? Colours.m3onPrimary : Colours.m3onSurfaceVariant
            Behavior on color { enabled: root.ready; CAnim {} }
          }
        }
      }
    }
  }
}
