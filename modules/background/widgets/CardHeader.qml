import QtQuick
import QtQuick.Layouts
import "../../.."

// A desktop widget's heading (the fork's modules/background/components/WidgetHeader.qml).
RowLayout {
  id: root
  property var card
  property string icon
  property string title
  readonly property real s: card ? Math.max(0.68, card.s) : 1
  Layout.fillWidth: true
  Layout.minimumWidth: 0
  spacing: Math.max(4, Math.round(Tk.spacing.small * s))
  MIcon { visible: root.icon !== ""; text: root.icon; size: Tk.scaled(Tk.iconSize.small, root.s); fill: 1; color: Colours.m3primary }
  MText {
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    elide: Text.ElideRight
    text: root.title.toUpperCase()
    font.pointSize: Tk.scaled(Tk.label.small, root.s)
    font.letterSpacing: 1.3
    weight: Font.DemiBold
    color: Colours.m3onSurfaceVariant
  }
}
