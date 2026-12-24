import QtQuick
import "../.."

// Settings › Launcher › "Clear usage history": forgets how often each app
// was launched (services/AppUsage.qml). The settings model lists it only while
// Rank by use is on. `first` and `last` come from ConnectedRect.
RowButton {
  id: root
  property var row
  property var settings

  property bool done: false
  readonly property bool empty: Object.keys(AppUsage.counts).length === 0
  icon: "delete_history"
  text: "Clear usage history"
  subtext: done && empty ? "Cleared" : "Forget how often each app was launched"
  disabled: !AppUsage.ready || empty
  onClicked: { AppUsage.clear(); done = true }
}
