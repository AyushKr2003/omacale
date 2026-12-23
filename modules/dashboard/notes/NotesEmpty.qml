import QtQuick
import QtQuick.Layouts
import "../../.."

// What an empty list says.
ColumnLayout {
  id: root
  property string icon
  property string title
  property string subtitle
  Layout.fillWidth: true
  Layout.topMargin: Tk.px(40)
  spacing: Tk.spacing.small
  MIcon { Layout.alignment: Qt.AlignHCenter; text: root.icon; size: Tk.iconSize.extraLarge; color: Colours.m3primary; opacity: 0.8 }
  MText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: root.title; font.pointSize: Tk.body.medium; wrapMode: Text.Wrap }
  MText {
    Layout.fillWidth: true
    visible: text !== ""
    horizontalAlignment: Text.AlignHCenter
    text: root.subtitle
    color: Colours.m3onSurfaceVariant
    wrapMode: Text.Wrap
  }
}
