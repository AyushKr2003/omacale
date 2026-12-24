import QtQuick
import QtQuick.Layouts
import "../../.."

// The heading over the cards of the fork's popouts (Audio, Keyboard locks,
// Notifications, ...).
MText {
  Layout.topMargin: Tk.padding.medium
  Layout.leftMargin: Tk.padding.small
  font.pointSize: Tk.body.medium
  weight: Font.Medium
}
