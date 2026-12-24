import QtQuick
import QtQuick.Layouts
import "../../.."

// Caelestia bar/popouts/LockStatus.qml: the caps and num lock states on a card.
ColumnLayout {
  id: page
  property var popouts

  width: Tk.sizes.lockStatusWidth
  spacing: Tk.spacing.medium

  PopoutTitle { text: "Keyboard locks" }

  PopoutCard {
    spacing: Tk.spacing.small
    MText { text: page.popouts.host.capsLock ? "Caps lock enabled" : "Caps lock disabled" }
    MText { text: page.popouts.host.numLock ? "Num lock enabled" : "Num lock disabled" }
  }
}
