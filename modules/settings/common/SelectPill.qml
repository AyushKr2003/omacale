import QtQuick
import QtQuick.Layouts
import "../../.."

// Caelestia components/controls/SplitButton.qml (tonal): the current choice
// and a chevron, either of which opens the choices (Settings.openMenu).
Row {
  id: root
  property var settings
  property var options: []        // [{ value, label, icon? }]
  property string value
  signal picked(string value)
  readonly property var current: (options || []).find(o => o.value === value) || (options || [])[0]
  readonly property bool open: !!settings && settings.menuOwner === root
  readonly property real vPad: Tk.padding.small
  function toggle() { settings.openMenu(root, chev, options, value, v => root.picked(v)) }

  spacing: Math.floor(Tk.spacing.extraSmall / 2)

  Rectangle {
    height: chev.height
    width: textRow.implicitWidth + Tk.padding.medium * 2
    color: Colours.m3secondaryContainer
    topLeftRadius: height / 2; bottomLeftRadius: height / 2
    topRightRadius: Tk.rounding.medium / 2; bottomRightRadius: Tk.rounding.medium / 2
    StateLayer { color: Colours.m3onSecondaryContainer; onClicked: root.toggle() }
    RowLayout {
      id: textRow
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: Math.floor(root.vPad / 4)
      spacing: Tk.spacing.small
      MIcon { Layout.alignment: Qt.AlignVCenter; visible: text !== ""; text: root.current && root.current.icon ? root.current.icon : ""; fill: 1; color: Colours.m3onSecondaryContainer; animate: true }
      MText {
        Layout.alignment: Qt.AlignVCenter
        // The pill eases to the new label's width.
        Layout.preferredWidth: implicitWidth
        clip: true
        text: root.current ? root.current.label : ""
        color: Colours.m3onSecondaryContainer
        animate: true
        Behavior on Layout.preferredWidth { Anim { type: "emphasized" } }
      }
    }
  }
  Rectangle {
    id: chev
    property real rad: root.open ? height / 2 : Tk.rounding.medium / 2
    height: expandIcon.implicitHeight + root.vPad * 2
    width: height
    color: Colours.m3secondaryContainer
    topRightRadius: height / 2; bottomRightRadius: height / 2
    topLeftRadius: rad; bottomLeftRadius: rad
    Behavior on rad { Anim {} }
    StateLayer { color: Colours.m3onSecondaryContainer; onClicked: root.toggle() }
    MIcon {
      id: expandIcon
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: root.open ? 0 : -Math.floor(root.vPad / 4)
      text: "expand_more"
      color: Colours.m3onSecondaryContainer
      rotation: root.open ? 180 : 0
      Behavior on anchors.horizontalCenterOffset { Anim {} }
      Behavior on rotation { Anim {} }
    }
  }
}
