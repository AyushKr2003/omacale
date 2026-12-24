import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/FocusMath.js" as M

// Today against the daily goal (the fork's FocusTab.qml, 2B).
GlassCard {
  id: root
  readonly property int goal: Math.max(1, Config.o.focus.dailyGoalMins) * 60
  readonly property int remaining: Math.max(0, goal - FocusLedger.todaySecs)
  readonly property real part: Math.min(1, FocusLedger.todaySecs / goal)
  radius: Tk.rounding.extraLarge

  RowLayout {
    anchors.fill: parent
    anchors.margins: Tk.padding.medium
    spacing: Tk.spacing.medium
    CircularProgress {
      implicitSize: Tk.px(96)
      strokeWidth: Tk.px(6)
      startAngle: -225
      sweepAngle: 270
      value: root.part
      fgColour: Colours.m3tertiary
      Behavior on clampedVal { Anim {} }
      Column {
        anchors.centerIn: parent
        MIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "track_changes"; fill: 1; color: Colours.m3tertiary }
        MText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.floor(root.part * 100) + "%"; font.pointSize: Tk.title.medium; weight: Font.Medium; color: Colours.m3tertiary }
      }
    }
    ColumnLayout {
      Layout.fillWidth: true
      spacing: Tk.px(3)
      MText { Layout.fillWidth: true; text: "Daily goal"; font.pointSize: Tk.title.small; elide: Text.ElideRight }
      MText {
        Layout.fillWidth: true
        text: M.human(FocusLedger.todaySecs) + " / " + M.human(root.goal)
        font.pointSize: Tk.body.medium
        weight: Font.DemiBold
        color: Colours.m3tertiary
        elide: Text.ElideRight
      }
      MText { Layout.fillWidth: true; text: FocusLedger.todaySessions + (FocusLedger.todaySessions === 1 ? " session today" : " sessions today"); font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant; elide: Text.ElideRight }
      FocusChip {
        icon: root.remaining > 0 ? "schedule" : "check_circle"
        text: root.remaining > 0 ? M.human(root.remaining) + " left" : "Goal reached"
        accent: root.remaining > 0 ? Colours.m3onSurfaceVariant : Colours.m3primary
      }
    }
  }
}
