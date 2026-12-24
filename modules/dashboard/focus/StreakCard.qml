import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/FocusMath.js" as M

// The streak and this week's days (the fork's FocusTab.qml, 2A).
GlassCard {
  id: root
  readonly property var today: M.fromKey(FocusLedger.todayKey)
  radius: Tk.rounding.extraLarge
  HoverHandler { id: hover }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: Tk.padding.medium
    spacing: Tk.px(6)
    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      MIcon { text: "local_fire_department"; fill: 1; size: Tk.iconSize.medium; color: Colours.m3primary }
      MText { Layout.fillWidth: true; text: "Streak"; font.pointSize: Tk.title.small }
      FocusChip {
        clickable: true
        icon: "bedtime"
        text: "Rest"
        on: FocusLedger.restToday
        activeFill: Colours.m3tertiaryContainer
        activeAccent: Colours.m3onTertiaryContainer
        onClicked: FocusLedger.toggleRest()
      }
    }
    RowLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      spacing: Tk.spacing.small
      ColumnLayout {
        Layout.fillWidth: true
        spacing: 1
        MText {
          Layout.fillWidth: true
          text: FocusLedger.streak === 1 ? "1 day so far" : FocusLedger.streak > 1 ? FocusLedger.streak + " days in a row" : "Start a streak today"
          color: FocusLedger.streak > 0 ? Colours.m3primary : Colours.m3onSurface
          elide: Text.ElideRight
        }
        MText {
          Layout.fillWidth: true
          text: FocusLedger.restToday ? "Resting today: the streak is safe" : "Counts after " + M.human(FocusLedger.thresholdSecs) + " in a day"
          font.pointSize: Tk.label.small
          color: Colours.m3onSurfaceVariant
          elide: Text.ElideRight
        }
      }
      MShape {
        implicitSize: Tk.px(44)
        shape: FocusLedger.streak >= 7 ? "softBurst" : FocusLedger.streak >= 3 ? "sunny" : "cookie4"
        color: Colours.m3secondaryContainer
        MText { anchors.centerIn: parent; text: FocusLedger.streak + "d"; font.pointSize: Tk.font(FocusLedger.streak > 99 ? 9 : 12); weight: Font.Bold; color: Colours.m3primary }
      }
    }
    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.px(4)
      Repeater {
        model: M.weekKeys(root.today)
        ColumnLayout {
          id: day
          required property string modelData
          required property int index
          readonly property bool isToday: modelData === FocusLedger.todayKey
          readonly property string kind: M.dayState(FocusLedger.days, modelData, root.today, FocusLedger.thresholdSecs)
          Layout.fillWidth: true
          spacing: 2
          Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Tk.px(26)
            implicitHeight: Tk.px(26)
            HoverHandler { id: dayHover }
            MShape {
              anchors.centerIn: parent
              implicitSize: Tk.px(day.isToday ? 26 : 22)
              shape: day.kind === "done" ? "cookie6" : day.isToday ? "sunny" : "circle"
              color: day.kind === "done" ? Colours.m3tertiaryContainer : day.kind === "rest" ? Colours.m3secondaryContainer
                : day.isToday ? Colours.m3primaryContainer : Colours.m3surfaceContainerHigh
            }
            Loader {
              anchors.centerIn: parent
              active: day.kind === "done"
              sourceComponent: StreakFlame { implicitWidth: Tk.px(15); implicitHeight: Tk.px(15); playing: hover.hovered || dayHover.hovered }
            }
            MIcon { visible: day.kind === "rest"; anchors.centerIn: parent; text: "bedtime"; color: Colours.m3onSecondaryContainer }
          }
          MText {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.locale().dayName((day.index + 1) % 7, Locale.NarrowFormat)
            font.pointSize: Tk.label.small
            weight: day.isToday ? Font.Bold : Font.Medium
            color: day.isToday ? Colours.m3primary : day.index > 4 ? Colours.m3tertiary : Colours.m3onSurfaceVariant
          }
        }
      }
    }
  }
}
