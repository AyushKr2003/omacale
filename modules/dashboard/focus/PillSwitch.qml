import QtQuick
import "../../.."

// The fork's expanding pill switcher: icons in a track, the picked one open
// with its name on a pill that slides between them.
Rectangle {
  id: root
  property var options: []        // [{ value, label, icon }]
  property var value
  property real slot: Tk.px(40)
  property color accent: Colours.m3primary
  property color onAccent: Colours.m3onPrimary
  signal picked(var value)

  readonly property int index: Math.max(0, options.findIndex(o => o.value === value))
  readonly property Item current: rep.count > index ? rep.itemAt(index) : null

  implicitWidth: row.width
  implicitHeight: Tk.px(34)
  radius: height / 2
  color: Colours.m3surfaceContainerHigh

  Rectangle {
    x: root.index * root.slot
    width: root.current ? root.current.target : root.slot
    height: parent.height
    radius: height / 2
    color: root.accent
    Behavior on x { Anim { type: "emphasized" } }
    Behavior on width { Anim { type: "emphasized" } }
    Behavior on color { CAnim {} }
  }
  Row {
    id: row
    height: parent.height
    Repeater {
      id: rep
      model: root.options
      Item {
        id: opt
        required property var modelData
        required property int index
        readonly property bool on: root.index === index
        readonly property real target: on ? Math.ceil(icon.implicitWidth + Tk.spacing.small + label.implicitWidth + Tk.padding.medium * 2) : root.slot
        width: target
        height: row.height
        clip: true
        Behavior on width { Anim { type: "emphasized" } }
        StateLayer { radius: height / 2; color: opt.on ? root.onAccent : Colours.m3onSurface; onClicked: root.picked(opt.modelData.value) }
        MIcon {
          id: icon
          anchors.verticalCenter: parent.verticalCenter
          x: opt.on ? Tk.padding.medium : (root.slot - implicitWidth) / 2
          text: opt.modelData.icon
          fill: opt.on ? 1 : 0
          color: opt.on ? root.onAccent : Colours.m3onSurfaceVariant
          Behavior on x { Anim { type: "emphasized" } }
        }
        MText {
          id: label
          anchors.verticalCenter: parent.verticalCenter
          x: Tk.padding.medium + icon.implicitWidth + Tk.spacing.small
          text: opt.modelData.label
          font.pointSize: Tk.label.medium
          weight: Font.DemiBold
          color: root.onAccent
          opacity: opt.on ? 1 : 0
          Behavior on opacity { Anim { type: "fastEffects" } }
        }
      }
    }
  }
}
