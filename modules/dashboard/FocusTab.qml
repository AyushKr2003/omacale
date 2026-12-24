import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import "../.."

// The fork's dashboard "Focus" tab (modules/dashboard/FocusTab.qml): the
// timer, the streak, goal and countdowns, and the history.
Item {
  id: root
  property bool active: false
  property string view: "study"      // study | heat | apps
  property bool adding: false
  // As NotesTab's: a countdown being added holds the drawer and the keyboard.
  readonly property bool typing: active && adding
  readonly property bool inField: typing
  function takeFocus() { if (!typing) return false; editor.takeFocus(); return true }
  function back() { adding = false }
  onTypingChanged: if (typing) Qt.callLater(takeFocus)
  onActiveChanged: if (active) FocusLedger.refresh(); else adding = false

  readonly property real narrow: Math.max(0, Tk.px(1180) - (Screen.width - Tk.px(160)))
  implicitWidth: Tk.px(1180) - Math.min(narrow, Tk.px(120))
  implicitHeight: Tk.px(480)

  RowLayout {
    anchors.fill: parent
    spacing: Tk.spacing.medium
    FocusStation {
      active: root.active
      Layout.preferredWidth: Tk.px(286)
      Layout.fillHeight: true
    }
    Item {
      Layout.preferredWidth: Tk.px(328)
      Layout.fillHeight: true
      ColumnLayout {
        anchors.fill: parent
        spacing: Tk.spacing.small
        enabled: !root.adding
        opacity: root.adding ? 0 : 1
        visible: opacity > 0.001
        Behavior on opacity { Anim { type: "effects" } }
        StreakCard { Layout.fillWidth: true; Layout.preferredHeight: Tk.px(162) }
        GoalCard { Layout.fillWidth: true; Layout.preferredHeight: Tk.px(130) }
        CountdownCard { Layout.fillWidth: true; Layout.fillHeight: true; onAddRequested: { editor.begin(); root.adding = true } }
      }
      CountdownEditor {
        id: editor
        anchors.fill: parent
        enabled: root.adding
        opacity: root.adding ? 1 : 0
        visible: opacity > 0.001
        onClosed: root.adding = false
        Behavior on opacity { Anim { type: "effects" } }
      }
    }
    GlassCard {
      Layout.fillWidth: true
      Layout.fillHeight: true
      radius: Tk.rounding.extraLarge
      ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tk.padding.large
        spacing: Tk.spacing.medium
        RowLayout {
          Layout.fillWidth: true
          spacing: Tk.spacing.small
          MIcon { text: root.view === "study" ? "school" : root.view === "heat" ? "calendar_month" : "monitoring"; size: Tk.iconSize.medium; color: Colours.m3primary }
          MText { Layout.fillWidth: true; text: root.view === "study" ? "Study breakdown" : root.view === "heat" ? "Consistency" : "Screen time"; font.pointSize: Tk.title.medium; elide: Text.ElideRight }
          PillSwitch {
            slot: Tk.px(38)
            options: [{ value: "study", label: "Focus", icon: "local_fire_department" }, { value: "heat", label: "Consistency", icon: "calendar_month" }, { value: "apps", label: "Screen time", icon: "monitoring" }]
            value: root.view
            onPicked: v => root.view = v
          }
        }
        Item {
          Layout.fillWidth: true
          Layout.fillHeight: true
          component Fade: Anim { type: "effects" }
          StudyBreakdown { anchors.fill: parent; active: root.active && root.view === "study"; opacity: root.view === "study" ? 1 : 0; visible: opacity > 0.001; Behavior on opacity { Fade {} } }
          Consistency { anchors.fill: parent; active: root.active && root.view === "heat"; opacity: root.view === "heat" ? 1 : 0; visible: opacity > 0.001; Behavior on opacity { Fade {} } }
          StudyBreakdown { apps: true; anchors.fill: parent; active: root.active && root.view === "apps"; opacity: root.view === "apps" ? 1 : 0; visible: opacity > 0.001; Behavior on opacity { Fade {} } }
        }
      }
    }
  }
}
