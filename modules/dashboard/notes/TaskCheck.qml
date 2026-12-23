import QtQuick
import "../../.."

// The fork's to-do checkbox: a square that morphs into the task's own shape.
Item {
  id: root
  property bool checked: false
  property string shape: "cookie4"
  signal clicked()

  implicitWidth: Tk.px(24)
  implicitHeight: Tk.px(24)

  StateLayer { id: state; radius: height / 2; onClicked: root.clicked() }
  MShape {
    anchors.centerIn: parent
    implicitSize: Tk.px(18)
    shape: root.checked ? root.shape : "square"
    color: root.checked ? Colours.m3primary : "transparent"
    strokeColor: root.checked || state.containsMouse ? Colours.m3primary : Colours.m3outline
    strokeWidth: root.checked ? 0 : 1.5
    scale: state.pressed ? 0.88 : state.containsMouse ? 1.08 : 1
    Behavior on scale { Anim { type: "fastSpatial" } }
    MIcon {
      anchors.centerIn: parent
      text: "check"
      size: Tk.label.medium
      color: Colours.m3onPrimary
      opacity: root.checked ? 1 : 0
      scale: root.checked ? 1 : 0.4
      Behavior on opacity { Anim { type: "fastEffects" } }
      Behavior on scale { Anim {} }
    }
  }
}
