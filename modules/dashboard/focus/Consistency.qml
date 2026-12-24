import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/FocusMath.js" as M

// Sixteen weeks of study as a heatmap, and all of it by subject (the fork's
// FocusTab.qml, view 1). Worked out by the minute, not every second of a
// session.
ColumnLayout {
  id: root
  property bool active: false
  property var weeks: []
  property var all: ({ secs: 0, sessions: 0, active: 0 })
  property var split: []
  property int best: 0
  property var pointed: null

  readonly property var colours: [Colours.m3primary, Colours.m3tertiary, Colours.m3secondary, Colours.m3inversePrimary, Colours.m3outline]
  readonly property int goal: Config.o.focus.dailyGoalMins * 60
  readonly property string stamp: !active ? "" : [FocusLedger.ready, FocusLedger.todayKey, Math.floor(FocusLedger.todaySecs / 60), FocusLedger.todaySessions, FocusLedger.edits, FocusLedger.thresholdSecs, goal].join()
  onStampChanged: {
    if (stamp === "") return
    const d = FocusLedger.days, today = M.fromKey(FocusLedger.todayKey), keys = M.dayKeys(d)
    pointed = null
    weeks = M.heatmap(d, today, 16, FocusLedger.thresholdSecs, goal)
    all = M.totals(d, keys)
    split = M.breakdown(d, keys, 5)
    best = M.bestStreak(d, today, FocusLedger.thresholdSecs)
  }
  function shade(level) { return level > 0 ? Qt.alpha(Colours.m3primary, [0, 0.3, 0.52, 0.76, 1][level]) : Colours.m3surfaceContainerHigh }

  spacing: Tk.spacing.small

  Row {
    Layout.alignment: Qt.AlignHCenter
    spacing: Tk.spacing.small
    FocusChip { icon: "schedule"; accent: Colours.m3primary; text: "Total " + M.human(root.all.secs) }
    FocusChip { icon: "local_fire_department"; accent: Colours.m3tertiary; text: "Best " + root.best + "d" }
    FocusChip { icon: "task_alt"; text: root.all.sessions + (root.all.sessions === 1 ? " session" : " sessions") }
  }
  RowLayout {
    Layout.fillWidth: true
    MText {
      Layout.fillWidth: true
      readonly property var p: root.pointed
      text: !p ? "Last 16 weeks (" + root.all.active + (root.all.active === 1 ? " active day)" : " active days)")
        : Qt.formatDate(M.fromKey(p.key), "ddd, MMM d") + " · " + (p.secs > 0 ? M.human(p.secs) + ", " + p.sessions + (p.sessions === 1 ? " session" : " sessions") : p.rest ? "Rest day" : "No study logged")
      font.pointSize: Tk.label.small
      color: p ? Colours.m3primary : Colours.m3onSurfaceVariant
      elide: Text.ElideRight
    }
    Row {
      spacing: Tk.px(4)
      MText { anchors.verticalCenter: parent.verticalCenter; text: "Less"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
      Repeater { model: 5; Rectangle { required property int index; anchors.verticalCenter: parent.verticalCenter; width: Tk.px(10); height: width; radius: Tk.px(3); color: root.shade(index) } }
      MText { anchors.verticalCenter: parent.verticalCenter; text: "More"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
    }
  }
  Item {
    id: room
    Layout.fillWidth: true
    Layout.fillHeight: true
    readonly property real gap: Tk.px(4)
    readonly property real side: Tk.px(18)
    readonly property real cellW: Math.min(Tk.px(26), (width - side) / 16 - gap)
    readonly property real cellH: Math.min(Tk.px(24), (height - Tk.px(18)) / 7 - gap)
    Row {
      anchors.centerIn: parent
      spacing: room.gap
      Column {
        spacing: room.gap
        Item { width: room.side - room.gap; height: Tk.px(14) }
        Repeater {
          model: 7
          Item {
            required property int index
            width: room.side - room.gap
            height: room.cellH
            MText { anchors.centerIn: parent; text: Qt.locale().dayName((parent.index + 1) % 7, Locale.NarrowFormat); font.pointSize: Tk.label.small; color: parent.index > 4 ? Colours.m3tertiary : Colours.m3onSurfaceVariant }
          }
        }
      }
      Repeater {
        model: root.weeks
        Column {
          id: week
          required property var modelData
          spacing: room.gap
          Item {
            width: room.cellW
            height: Tk.px(14)
            MText { visible: week.modelData.month >= 0; text: visible ? Qt.locale().standaloneMonthName(week.modelData.month, Locale.ShortFormat) : ""; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
          }
          Repeater {
            model: week.modelData.days
            Rectangle {
              id: cell
              required property var modelData
              width: room.cellW
              height: room.cellH
              radius: Tk.px(5)
              opacity: modelData.future ? 0.22 : 1
              color: modelData.level === 0 && modelData.rest ? Colours.m3secondaryContainer : root.shade(modelData.level)
              border.width: hover.hovered ? 1.5 : modelData.today ? 1 : 0
              border.color: hover.hovered ? Colours.m3onSurface : Colours.m3tertiary
              HoverHandler {
                id: hover
                enabled: !cell.modelData.future
                onHoveredChanged: if (hovered) root.pointed = cell.modelData; else if (root.pointed === cell.modelData) root.pointed = null
              }
            }
          }
        }
      }
    }
  }
  Rectangle {
    Layout.fillWidth: true
    implicitHeight: splitCol.implicitHeight + Tk.padding.small * 2
    radius: Tk.rounding.large
    color: Colours.m3surfaceContainerHigh
    ColumnLayout {
      id: splitCol
      anchors.fill: parent
      anchors.margins: Tk.padding.small
      spacing: Tk.px(6)
      RowLayout {
        Layout.fillWidth: true
        MText { Layout.fillWidth: true; text: "All time by subject"; font.pointSize: Tk.label.small; weight: Font.DemiBold }
        MText { text: root.split.length ? M.human(root.all.secs) : "No sessions yet"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
      }
      Item {
        id: bar
        Layout.fillWidth: true
        implicitHeight: Tk.px(8)
        visible: root.split.length > 0
        readonly property int sum: root.split.reduce((n, x) => n + x.secs, 0)
        Row {
          spacing: 2
          Repeater {
            model: root.split
            Rectangle {
              required property var modelData
              required property int index
              width: Math.max(Tk.px(4), (bar.width - 2 * (root.split.length - 1)) * modelData.secs / Math.max(1, bar.sum))
              height: bar.height
              radius: height / 2
              color: root.colours[index]
            }
          }
        }
        clip: true
      }
      Flow {
        Layout.fillWidth: true
        visible: root.split.length > 0
        spacing: Tk.spacing.small
        Repeater {
          model: root.split
          Row {
            id: leg
            required property var modelData
            required property int index
            spacing: Tk.px(4)
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Tk.px(8); height: width; radius: width / 2; color: root.colours[leg.index] }
            MText {
              text: (leg.modelData.name === M.NONE ? "Untagged" : leg.modelData.name) + " " + M.human(leg.modelData.secs) + " (" + Math.round(leg.modelData.secs / Math.max(1, root.all.secs) * 100) + "%)"
              font.pointSize: Tk.label.small
              color: Colours.m3onSurfaceVariant
            }
          }
        }
      }
    }
  }
}
