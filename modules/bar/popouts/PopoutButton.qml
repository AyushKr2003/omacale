import QtQuick
import QtQuick.Layouts
import "../../.."

// Caelestia's popout footer: a full-width IconTextButton in primaryContainer
// with extraSmall vertical padding. `disabled` takes the clicks and the colour.
Rectangle {
  id: root
  property string icon
  property string label
  property bool disabled: false
  signal clicked()

  Layout.fillWidth: true
  Layout.topMargin: Tk.spacing.medium
  implicitHeight: row.implicitHeight + Tk.padding.extraSmall * 2
  radius: veil.pressed && !disabled ? Tk.rounding.small : height / 2
  color: disabled ? Qt.alpha(Colours.m3onSurface, 0.12) : Colours.m3primaryContainer
  Behavior on radius { Anim { type: "effects" } }
  Behavior on color { CAnim {} }

  StateLayer {
    id: veil
    disabled: root.disabled
    color: Colours.m3onPrimaryContainer
    onClicked: root.clicked()
  }
  RowLayout {
    id: row
    anchors.centerIn: parent
    spacing: Tk.spacing.small
    MIcon {
      text: root.icon
      size: Math.round(Tk.body.small * 1.2)
      color: root.disabled ? Qt.alpha(Colours.m3onSurface, 0.38) : Colours.m3onPrimaryContainer
    }
    MText {
      Layout.topMargin: 1
      text: root.label
      color: root.disabled ? Qt.alpha(Colours.m3onSurface, 0.38) : Colours.m3onPrimaryContainer
    }
  }
}
