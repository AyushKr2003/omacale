import QtQuick
import QtQuick.Layouts
import "../../.."

// The tab's small pills: figures, and choices when `clickable`.
Rectangle {
  id: root
  property string icon: ""
  property string text: ""
  property bool on: false
  property bool clickable: false
  property bool disabled: false
  property color accent: Colours.m3onSurfaceVariant
  property color fill: Colours.m3surfaceContainerHigh
  property color activeFill: Colours.m3primary
  property color activeAccent: Colours.m3onPrimary
  signal clicked()

  implicitWidth: row.implicitWidth + Tk.padding.small * 2
  implicitHeight: Tk.px(24)
  radius: height / 2
  color: on ? activeFill : fill
  opacity: disabled ? 0.45 : 1
  Behavior on color { CAnim {} }

  Loader {
    anchors.fill: parent
    active: root.clickable
    sourceComponent: StateLayer { radius: height / 2; disabled: root.disabled; color: root.on ? root.activeAccent : Colours.m3onSurface; onClicked: root.clicked() }
  }
  RowLayout {
    id: row
    anchors.centerIn: parent
    spacing: Tk.px(4)
    MIcon { visible: root.icon !== ""; text: root.icon; color: root.on ? root.activeAccent : root.accent }
    MText { text: root.text; font.pointSize: Tk.label.small; color: root.on ? root.activeAccent : root.accent }
  }
}
