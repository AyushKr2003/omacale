import QtQuick
import "../../.."

// A round step button; dimmed and out of the key cursor's reach when inactive.
Rectangle {
  id: root
  required property string icon
  property bool active: true
  signal clicked()

  implicitWidth: Tk.px(36)
  implicitHeight: Tk.px(36)
  radius: height / 2
  color: Colours.m3surfaceContainerHigh
  opacity: active ? 1 : 0.38
  Behavior on opacity { Anim { type: "fastEffects" } }

  StateLayer { radius: height / 2; disabled: !root.active; color: Colours.m3onSurface; onClicked: root.clicked() }
  MIcon { anchors.centerIn: parent; text: root.icon; size: Tk.iconSize.medium; color: Colours.m3onSurface }
}
