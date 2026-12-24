import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/FocusMath.js" as M

// A column chart with a day (or week) to step through over it: study time by
// subject, or, with `apps`, screen time by app.
ColumnLayout {
  id: root
  property bool active: false
  property bool apps: false
  property int step: 0
  property bool moving: false

  readonly property var today: M.fromKey(FocusLedger.todayKey)
  // Screen time has only days: 0 is today, which is scope 1.
  readonly property int scope: apps ? step + 1 : step
  readonly property int last: apps ? 6 : M.ALL
  readonly property var source: !active ? ({}) : apps ? ScreenTime.days : FocusLedger.days
  readonly property var keys: active ? M.scopeKeys(source, scope, today) : []
  readonly property var week: M.weekKeys(today)
  readonly property var colours: [Colours.m3primary, Colours.m3tertiary, Colours.m3secondary, Colours.m3inversePrimary, Colours.m3outline]
  readonly property var items: M.breakdown(source, keys, 5, apps ? "apps" : "subjects").map((x, i) => apps
    ? { name: ScreenTime.name(x.name), secs: x.secs, colour: Colours.m3primary, source: ScreenTime.icon(x.name), shape: "cookie6", icon: "apps" }
    : { name: x.name === M.NONE ? "Untagged" : x.name, secs: x.secs, colour: colours[i], shape: ["sunny", "cookie6", "gem", "softBurst", "cookie4"][i],
        icon: x.name === M.NONE ? "timer" : "menu_book", clickable: x.name === M.NONE && FocusTimer.subjects.length > 0 })
  readonly property int total: apps ? keys.reduce((n, k) => n + M.appSecs(source, k), 0) : M.totals(source, keys).secs
  readonly property int used: apps ? M.appCount(source, keys[0] || "") : 0
  readonly property var weekly: {
    if (!apps) return M.totals(source, week)
    const s = week.map(k => M.appSecs(source, k))
    return { secs: s.reduce((a, b) => a + b, 0), active: s.filter(x => x > 0).length, sessions: 0 }
  }
  readonly property string title: scope >= M.ALL ? "All time" : scope <= 0 ? "This week" : scope === 1 ? "Today" : scope === 2 ? "Yesterday"
    : Qt.formatDate(M.shifted(today, 1 - scope), "dddd, MMMM d")

  function go(d) { step = Math.max(0, Math.min(last, step + d)); moving = false; bars.rise() }
  onActiveChanged: if (active) { moving = false; if (apps) ScreenTime.mark(); bars.rise() }
  Timer { interval: 5000; repeat: true; running: root.active && root.apps; onTriggered: ScreenTime.mark() }

  spacing: Tk.spacing.small

  RowLayout {
    Layout.fillWidth: true
    IconButton { type: "tonal"; shapeMorph: true; icon: "chevron_left"; disabled: root.step >= root.last; onClicked: root.go(1) }
    Column {
      Layout.fillWidth: true
      MText { anchors.horizontalCenter: parent.horizontalCenter; text: root.title; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
      MText { anchors.horizontalCenter: parent.horizontalCenter; text: M.human(root.total); font.pointSize: Tk.font(24); weight: Font.Bold; color: Colours.m3primary }
    }
    IconButton { type: "tonal"; shapeMorph: true; icon: "chevron_right"; disabled: root.step <= 0; onClicked: root.go(-1) }
  }
  Row {
    Layout.alignment: Qt.AlignHCenter
    spacing: Tk.spacing.small
    FocusChip { icon: "schedule"; accent: Colours.m3primary; text: "Avg " + M.human(root.weekly.secs / Math.max(1, root.weekly.active)) + "/day" }
    FocusChip { icon: "date_range"; text: "Week " + M.human(root.weekly.secs) }
    FocusChip { icon: root.apps ? "apps" : "task_alt"; text: root.apps ? root.used + (root.used === 1 ? " app" : " apps") : root.weekly.sessions + (root.weekly.sessions === 1 ? " session" : " sessions") }
  }
  // Clicking the Untagged bar: whose time was that?
  RowLayout {
    Layout.fillWidth: true
    Layout.preferredHeight: root.moving ? Tk.px(28) : 0
    visible: Layout.preferredHeight > 0.5
    opacity: root.moving ? 1 : 0
    clip: true
    spacing: Tk.spacing.small
    Behavior on Layout.preferredHeight { Anim {} }
    Behavior on opacity { Anim { type: "fastEffects" } }
    MIcon { text: "swap_horiz"; color: Colours.m3primary }
    MText { text: "Move untagged to"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
    MFlickable {
      Layout.fillWidth: true
      implicitHeight: Tk.px(24)
      flickableDirection: Flickable.HorizontalFlick
      contentWidth: targets.implicitWidth
      clip: true
      Row {
        id: targets
        spacing: Tk.spacing.extraSmall
        Repeater {
          model: root.apps ? [] : FocusTimer.subjects
          FocusChip {
            required property string modelData
            clickable: true
            text: modelData
            fill: Colours.m3primaryContainer
            accent: Colours.m3onPrimaryContainer
            onClicked: { root.moving = false; FocusLedger.moveSubject(root.keys, M.NONE, modelData) }
          }
        }
      }
    }
    IconButton { type: "text"; icon: "close"; iconSize: Tk.iconSize.small; onClicked: root.moving = false }
  }
  Item {
    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    BarColumns { id: bars; anchors.fill: parent; visible: root.items.length > 0; items: root.items; total: root.total; onClicked: root.moving = !root.moving }
    Column {
      anchors.centerIn: parent
      visible: root.items.length === 0
      width: Tk.px(280)
      spacing: Tk.spacing.small
      MIcon { anchors.horizontalCenter: parent.horizontalCenter; text: root.apps ? "hourglass_empty" : "menu_book"; size: Tk.iconSize.extraLarge * 1.6; color: Colours.m3onSurfaceVariant }
      MText { anchors.horizontalCenter: parent.horizontalCenter; text: !root.apps ? "No study logged" : ScreenTime.on ? "Nothing recorded" : "Screen time is off"; font.pointSize: Tk.title.medium }
      MText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: !root.apps ? "Finish a focus session to see it by subject here" : ScreenTime.on ? "The apps you use most show here after a while" : "Turn it on in Settings › Panels › Focus timer"
        color: Colours.m3onSurfaceVariant
      }
    }
  }
}
