import QtQuick
import "../../.."

// A round handle on the outline of what is being arranged (the fork's
// WidgetWrapper.qml): "tune" opens its popover, the other resizes.
Rectangle {
  id: root
  property string icon
  property bool shown: false
  property bool active: false
  property alias cursorShape: area.cursorShape
  signal clicked()
  signal grabbed(point at)
  signal dragged(point at)
  signal dropped()
  signal canceled()
  width: Tk.px(28)
  height: width
  radius: width / 2
  color: active || area.containsMouse ? Colours.m3primary : Colours.m3secondaryContainer
  opacity: shown ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { Anim { type: "fastEffects" } }
  MIcon { anchors.centerIn: parent; text: root.icon; size: Tk.iconSize.small; color: root.active || area.containsMouse ? Colours.m3onPrimary : Colours.m3onSecondaryContainer }
  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    preventStealing: true
    cursorShape: Qt.PointingHandCursor
    // In the desktop's own coordinates: the handle moves as it resizes.
    onPressed: m => root.grabbed(mapToItem(null, m.x, m.y))
    onPositionChanged: m => { if (pressed) root.dragged(mapToItem(null, m.x, m.y)) }
    onReleased: root.dropped()
    onCanceled: root.canceled()
    onClicked: root.clicked()
  }
}
