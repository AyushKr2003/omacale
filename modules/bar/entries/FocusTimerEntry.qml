import QtQuick
import QtQuick.Layouts
import "../../.."

// The fork's bar/components/Pomodoro.qml: the focus timer's ring and time.
// Click starts and pauses it, right-click skips the phase (a timer not yet
// started is reset) and middle-click opens the dashboard's Focus tab.
Rectangle {
  id: entry
  required property var bar
  Component.onCompleted: bar.registerEntry(entry)
  Component.onDestruction: bar.unregisterEntry(entry)
  property string entryId: "focusTimer"
  readonly property bool shown: bar.cfg.focusTimer
  visible: shown
  Layout.alignment: bar.crossAlign
  readonly property color accent: FocusTimer.phase === "focus" ? Colours.m3primary : Colours.m3tertiary
  readonly property real ringSize: Math.max(Tk.px(20), Math.min(Tk.px(24), Tk.barInner - Tk.px(14)))
  // A vertical bar has no room for mm:ss: the largest unit alone.
  readonly property string compactTime: {
    const s = FocusTimer.stopwatch ? FocusTimer.elapsed : Math.max(0, FocusTimer.remaining)
    return s >= 3600 ? Math.floor(s / 3600) + "h" : s >= 60 ? Math.ceil(s / 60) + "m" : s + "s"
  }
  implicitWidth: bar.vertical ? Tk.barInner : row.implicitWidth + Tk.padding.medium * 2
  implicitHeight: bar.vertical ? col.implicitHeight + Tk.padding.small * 2 : Tk.barInner
  radius: Tk.rounding.full
  color: FocusTimer.running ? Qt.alpha(accent, 0.14) : Colours.m3surfaceContainer
  Behavior on color { CAnim {} }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: e => {
      if (e.button === Qt.MiddleButton) bar.host.toggle("dashboard", "focus")
      else if (e.button === Qt.LeftButton) FocusTimer.toggle()
      else if (FocusTimer.active) FocusTimer.skip()
      else FocusTimer.reset()
    }
  }

  component Ring: CircularProgress {
    implicitSize: entry.ringSize
    strokeWidth: 2
    spacing: 2
    hasEndIndicator: false
    value: FocusTimer.progress
    fgColour: entry.accent
    MIcon {
      anchors.centerIn: parent
      text: FocusTimer.active && !FocusTimer.running ? "pause" : FocusTimer.phaseIcon
      color: entry.accent
      size: Math.round(entry.ringSize * 0.5)
    }
  }

  RowLayout {
    id: row
    anchors.centerIn: parent
    visible: !bar.vertical
    spacing: Tk.spacing.small
    Ring { Layout.alignment: Qt.AlignVCenter }
    MText {
      Layout.alignment: Qt.AlignVCenter
      text: FocusTimer.display
      font.pointSize: Tk.body.small
      weight: Font.DemiBold
      color: FocusTimer.running ? entry.accent : Colours.m3onSurface
    }
    MText {
      visible: FocusTimer.phase === "focus" && FocusTimer.subject !== ""
      Layout.alignment: Qt.AlignVCenter
      Layout.maximumWidth: Tk.px(80)
      text: FocusTimer.subject
      font.pointSize: Tk.label.small
      color: Colours.m3onSurfaceVariant
      elide: Text.ElideRight
    }
  }
  ColumnLayout {
    id: col
    anchors.centerIn: parent
    visible: bar.vertical
    spacing: Tk.spacing.extraSmall
    Ring { Layout.alignment: Qt.AlignHCenter }
    MText {
      Layout.alignment: Qt.AlignHCenter
      text: entry.compactTime
      font.pointSize: Tk.label.small
      weight: Font.DemiBold
      color: FocusTimer.running ? entry.accent : Colours.m3onSurface
    }
  }

  function navStops() {
    return [{ item: entry, act: () => FocusTimer.toggle() }]
  }
}
