import QtQuick
import QtQuick.Layouts
import "../../.."

// Caelestia bar/popouts/Notifications.qml: Do not disturb and Clear all, for
// the bar's notification icon. Both go through NotifService, as the sidebar's.
ColumnLayout {
  id: page
  property var popouts

  width: Tk.sizes.notificationsWidth
  spacing: Tk.spacing.medium
  // d: toggle Do not disturb, as in the sidebar.
  function navText(t) { if (t === "d") NotifService.toggleDnd() }

  PopoutTitle { text: "Notifications" }

  PopoutCard {
    RowLayout {
      Layout.fillWidth: true
      Layout.rightMargin: Tk.padding.small
      spacing: Tk.spacing.medium
      MText { Layout.fillWidth: true; text: "Do not disturb"; elide: Text.ElideRight }
      // Bound, not set: the switch follows the state when it changes elsewhere
      // (the sidebar, the focus timer), and waits for the file on its own click.
      MSwitch { checked: NotifService.dnd; onToggled: NotifService.toggleDnd() }
    }
    MText {
      Layout.fillWidth: true
      text: NotifService.dnd ? "Notifications off" : NotifService.count + " unread"
      color: Colours.m3onSurfaceVariant
      font.pointSize: Tk.body.small
      elide: Text.ElideRight
    }
  }

  PopoutButton {
    icon: "clear_all"
    label: "Clear all"
    disabled: NotifService.count === 0
    onClicked: NotifService.clearAll()
  }
}
