import QtQuick
import QtQuick.Layouts
import "../../.."

// One hour under the curve: label, icon, chance of rain (only from 20%).
ColumnLayout {
  id: root
  property string label
  property string icon
  property int precip
  property bool now
  property bool midnight

  spacing: Tk.spacing.extraSmall

  MText {
    Layout.alignment: Qt.AlignHCenter
    text: root.label
    weight: root.now || root.midnight ? Font.DemiBold : Font.Normal
    color: root.now ? Colours.m3tertiary : root.midnight ? Colours.m3primary : Colours.m3onSurfaceVariant
  }
  MIcon { Layout.alignment: Qt.AlignHCenter; text: root.icon; size: Tk.iconSize.large; color: Colours.m3secondary }
  Rectangle {
    Layout.alignment: Qt.AlignHCenter
    implicitWidth: rain.implicitWidth + Tk.padding.small * 2
    implicitHeight: rain.implicitHeight + Tk.padding.extraSmall * 2
    radius: height / 2
    color: Qt.alpha(Colours.m3secondary, 0.1 + 0.3 * (root.precip / 100))
    opacity: root.precip >= 20 ? 1 : 0
    MText { id: rain; anchors.centerIn: parent; text: root.precip + "%"; weight: Font.DemiBold; color: Colours.m3secondary }
  }
}
