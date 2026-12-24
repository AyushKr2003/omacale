import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."

// The fork's pill (caelestia_fork_vacuited modules/notch/Pill.qml): clock,
// focus timer, spinning cover, track and a few cava bars, with the buttons in
// a drawer under them. Every section grows in on its own progress, and the
// pill's size follows them.
Item {
  id: root

  property var cfg
  property var player: null
  property bool live: true
  property bool showMedia: true
  property bool showClock: false
  property bool showFocus: false
  property bool compact: false
  property bool expanded: false
  property int minCollapsedHeight: 0

  // The first size is taken as it is; everything after it moves.
  property bool ready: false
  Component.onCompleted: Qt.callLater(() => root.ready = true)

  readonly property bool playing: !!player && player.isPlaying
  readonly property string title: player ? player.trackTitle || "" : ""
  readonly property string artist: player ? player.trackArtist || "" : ""
  readonly property bool both: cfg.showArtist && artist !== "" && title !== ""
  readonly property bool inlineClock: cfg.clockLayout === "inline"
  readonly property bool showDate: cfg.showDate && (!compact || inlineClock)

  property real clockProg: showClock ? 1 : 0
  property real mediaProg: showMedia ? 1 : 0
  property real focusProg: showFocus ? 1 : 0
  property real clockDivProg: showClock && (showFocus || showMedia) ? 1 : 0
  property real focusDivProg: showFocus && showMedia ? 1 : 0
  property real expandProg: expanded ? 1 : 0
  Behavior on clockProg { enabled: root.ready; Anim {} }
  Behavior on mediaProg { enabled: root.ready; Anim {} }
  Behavior on focusProg { enabled: root.ready; Anim {} }
  Behavior on clockDivProg { enabled: root.ready; Anim { type: "effects" } }
  Behavior on focusDivProg { enabled: root.ready; Anim { type: "effects" } }
  Behavior on expandProg { enabled: root.ready; Anim {} }

  readonly property int coverSize: compact ? Math.max(14, Math.round(Tk.padding.large * 0.95)) : Math.max(22, Math.round(Tk.padding.extraLarge * 0.92))
  readonly property int hPad: compact ? Tk.padding.small + 2 : Tk.padding.large
  readonly property int vPad: compact ? Math.max(4, Tk.padding.extraSmall) : Tk.padding.small
  readonly property int drawerGap: compact ? Tk.spacing.small : Tk.spacing.medium
  readonly property int titleMax: compact ? Math.min(Tk.px(cfg.maxTitleWidth), Tk.px(160)) : Tk.px(cfg.maxTitleWidth)
  readonly property int textSize: compact ? Tk.label.medium : Tk.title.small
  // MText pins the optical size when the font changes, which loops when the
  // size changes under it (compact); given here, the two change together.
  readonly property var textAxes: ({ "ROND": 25, "opsz": textSize })

  // A new track's title widens the pill instead of jumping it.
  property real mediaWidth: mediaRow.implicitWidth
  Behavior on mediaWidth { enabled: root.ready && root.showMedia; Anim {} }

  readonly property real baseWidth: row.implicitWidth + hPad * 2
  readonly property real openWidth: Math.max(baseWidth + Tk.padding.medium, controls.implicitWidth + hPad * 2)
  readonly property real naturalBaseHeight: row.implicitHeight + vPad * 2
  readonly property real baseHeight: Math.max(naturalBaseHeight, root.minCollapsedHeight)
  readonly property real rowY: Math.round((baseHeight - row.implicitHeight) / 2)
  readonly property real openHeight: rowY + row.implicitHeight + drawerGap + controls.implicitHeight + vPad + 2

  // expandProg overshoots, so the pill may dip under its resting size as it
  // closes, but not far.
  implicitWidth: Math.max(baseWidth * 0.88, baseWidth + (openWidth - baseWidth) * expandProg)
  implicitHeight: Math.max(baseHeight * 0.86, baseHeight + Math.max(0, openHeight - baseHeight) * expandProg)

  SystemClock {
    id: clock
    enabled: root.showClock
    precision: root.cfg.showClockSeconds ? SystemClock.Seconds : SystemClock.Minutes
  }

  component Divider: Rectangle {
    property real prog: 0
    visible: prog > 0.01
    Layout.alignment: Qt.AlignVCenter
    Layout.preferredWidth: Math.max(1, Math.round(2 * prog))
    Layout.preferredHeight: Math.round(root.coverSize * 0.65)
    radius: Tk.rounding.full
    opacity: prog * 0.7
    color: Colours.m3outlineVariant
  }

  RowLayout {
    id: row
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.rowY
    spacing: root.compact ? Tk.spacing.small : Tk.spacing.medium

    // ---- clock
    Item {
      visible: root.clockProg > 0.005
      Layout.alignment: Qt.AlignVCenter
      implicitWidth: clockGrid.implicitWidth * Math.max(0, root.clockProg)
      implicitHeight: clockGrid.implicitHeight
      opacity: Math.min(1, root.clockProg)
      scale: 0.85 + 0.15 * root.clockProg
      clip: true

      GridLayout {
        id: clockGrid
        anchors.centerIn: parent
        columns: root.inlineClock ? 3 : 1
        rowSpacing: 0
        columnSpacing: Tk.spacing.small

        RowLayout {
          Layout.alignment: Qt.AlignCenter
          spacing: Tk.spacing.extraSmall
          MText {
            text: Sys.hour(clock.date) + Qt.formatTime(clock.date, root.cfg.showClockSeconds ? ":mm:ss" : ":mm")
            color: Colours.m3primary
            font.pointSize: root.textSize
            axes: root.textAxes
            weight: Font.DemiBold
          }
          MText {
            visible: Sys.h12
            text: Qt.formatTime(clock.date, "AP").toLowerCase()
            color: Colours.m3primary
            font.pointSize: Tk.label.small
          }
        }
        MText {
          visible: root.showDate && root.inlineClock
          Layout.alignment: Qt.AlignVCenter
          text: "•"
          color: Colours.m3outlineVariant
          font.pointSize: Tk.label.small
        }
        MText {
          visible: root.showDate
          Layout.alignment: Qt.AlignCenter
          text: Qt.formatDate(clock.date, root.cfg.dateFormat || "ddd d MMM")
          color: Colours.m3onSurfaceVariant
          font.pointSize: Tk.label.small
        }
      }
    }

    Divider { prog: root.clockDivProg }

    // ---- focus timer
    Item {
      visible: root.focusProg > 0.005
      Layout.alignment: Qt.AlignVCenter
      implicitWidth: focusRow.implicitWidth * Math.max(0, root.focusProg)
      implicitHeight: focusRow.implicitHeight
      opacity: Math.min(1, root.focusProg)
      scale: 0.85 + 0.15 * root.focusProg
      clip: true

      RowLayout {
        id: focusRow
        readonly property color accent: FocusTimer.phase === "focus" ? Colours.m3primary : Colours.m3tertiary
        anchors.centerIn: parent
        spacing: Tk.spacing.small

        CircularProgress {
          Layout.alignment: Qt.AlignVCenter
          implicitSize: root.coverSize + 2
          strokeWidth: root.compact ? 2 : 3
          spacing: 2
          hasEndIndicator: false
          value: FocusTimer.progress
          fgColour: focusRow.accent
          MIcon {
            anchors.centerIn: parent
            text: FocusTimer.running ? FocusTimer.phaseIcon : "pause"
            color: focusRow.accent
            size: Math.max(6, Math.round(root.coverSize * 0.42))
          }
        }
        MText {
          Layout.alignment: Qt.AlignVCenter
          text: FocusTimer.display
          color: FocusTimer.running ? focusRow.accent : Colours.m3onSurface
          font.pointSize: root.textSize
          axes: root.textAxes
          weight: Font.DemiBold
        }
        Rectangle {
          readonly property int maxWidth: Tk.px(root.compact ? 84 : 110)
          readonly property int pad: (root.compact ? Tk.padding.small : Tk.padding.medium) * 2
          visible: FocusTimer.phase === "focus" && (FocusTimer.subject !== "" || FocusTimer.subjects.length > 0)
          Layout.alignment: Qt.AlignVCenter
          implicitWidth: Math.min(subject.implicitWidth + pad, maxWidth)
          implicitHeight: subject.implicitHeight + 2
          radius: height / 2
          color: FocusTimer.subject !== "" ? Colours.m3secondaryContainer : Colours.m3surfaceContainerHigh
          MText {
            id: subject
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.maxWidth - parent.pad)
            text: FocusTimer.subject || "General"
            color: FocusTimer.subject !== "" ? Colours.m3onSecondaryContainer : Colours.m3onSurfaceVariant
            font.pointSize: Tk.label.small
            weight: Font.Medium
            elide: Text.ElideRight
          }
        }
      }
    }

    Divider { prog: root.focusDivProg }

    // ---- media
    Item {
      visible: root.mediaProg > 0.005
      Layout.alignment: Qt.AlignVCenter
      implicitWidth: root.mediaWidth * Math.max(0, root.mediaProg)
      implicitHeight: mediaRow.implicitHeight
      opacity: Math.min(1, root.mediaProg)
      scale: 0.85 + 0.15 * root.mediaProg
      clip: true

      RowLayout {
        id: mediaRow
        anchors.centerIn: parent
        spacing: Tk.spacing.small

        CoverArt {
          Layout.alignment: Qt.AlignVCenter
          Layout.preferredWidth: root.coverSize
          Layout.preferredHeight: root.coverSize
          source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
          playing: root.live && root.playing
        }
        MText {
          Layout.alignment: Qt.AlignVCenter
          Layout.maximumWidth: root.titleMax
          text: root.both && root.cfg.artistFirst ? root.artist : root.title
          font.pointSize: root.textSize
          axes: root.textAxes
          weight: Font.Medium
          elide: Text.ElideRight
        }
        MText {
          visible: root.both
          Layout.alignment: Qt.AlignVCenter
          text: "-"
          color: Colours.m3outlineVariant
          font.pointSize: root.textSize
          axes: root.textAxes
        }
        MText {
          visible: root.both
          Layout.alignment: Qt.AlignVCenter
          Layout.maximumWidth: root.titleMax
          text: root.cfg.artistFirst ? root.title : root.artist
          font.pointSize: root.textSize
          axes: root.textAxes
          weight: Font.Medium
          elide: Text.ElideRight
        }

        // The fork's C++ VisualiserBars in one mirrored row: a handful of
        // plain rectangles, stepped 30 times a second while music plays and
        // not at all once they have settled.
        Item {
          id: bars
          readonly property int count: root.compact ? 5 : 7
          readonly property int gap: Math.max(2, Math.round(Tk.spacing.extraSmall * 0.5))
          readonly property real barWidth: (width - gap * (count - 1)) / count
          readonly property bool moving: root.live && root.showMedia && root.playing
          property var levels: Array(count).fill(0.12)
          property real phase: 0
          property bool settled: true
          onCountChanged: levels = Array(count).fill(0.12)
          onMovingChanged: settled = false

          Layout.alignment: Qt.AlignVCenter
          Layout.preferredWidth: Math.round(Math.max(root.coverSize * 1.45, count * (root.compact ? 3 : 3.5) + (count - 1) * gap))
          Layout.preferredHeight: root.coverSize

          // cava runs only while something holds it (Sys.visualiserWanted).
          onHoldChanged: Sys.visualiserWanted += hold ? 1 : -1
          readonly property bool hold: moving
          Component.onDestruction: if (hold) Sys.visualiserWanted -= 1

          // Where each bar is heading: its share of cava's bars at their
          // peak, a gentle wave when cava has nothing (not installed, or a
          // player it can't hear), or at rest.
          function targets() {
            const out = []
            const v = Sys.visValues
            const heard = moving && v.some(x => x > 0.02)
            for (let i = 0; i < count; i++) {
              if (!moving) { out.push(0.12); continue }
              if (heard) {
                const a = Math.floor(i * v.length / count)
                const b = Math.max(a + 1, Math.floor((i + 1) * v.length / count))
                out.push(Math.min(1, 0.12 + Math.max(...v.slice(a, b)) * 1.35))
              } else {
                const envelope = 0.55 + 0.45 * (1 - Math.abs((i + 0.5) / count * 2 - 1))
                const wave = 0.5 + 0.32 * Math.sin(phase * (1 + i * 0.19) + i * 1.7) + 0.18 * Math.sin(phase * (2.2 + i * 0.11) + i * 0.7)
                out.push(Math.max(0.12, Math.min(1, 0.18 + 0.55 * envelope * wave)))
              }
            }
            return out
          }

          Timer {
            interval: 33
            repeat: true
            running: bars.moving || !bars.settled
            onTriggered: {
              bars.phase += 0.033 * 4
              // VisualiserBars::advance's exponential step.
              const k = 1 - Math.exp(-33 / (Tk.durations.defaultEffects / 3))
              const to = bars.targets()
              let still = true
              bars.levels = to.map((t, i) => {
                const d = t - (bars.levels[i] || 0)
                if (Math.abs(d) <= 0.005) return t
                still = false
                return t - d * (1 - k)
              })
              bars.settled = still
            }
          }

          Repeater {
            model: bars.count
            Rectangle {
              required property int index
              x: index * (bars.barWidth + bars.gap)
              width: bars.barWidth
              height: Math.max(width, bars.height * (bars.levels[index] || 0))
              y: (bars.height - height) / 2
              radius: width / 2
              color: Colours.m3primary
            }
          }
        }
      }
    }
  }

  // ---- controls
  Item {
    visible: root.expandProg > 0.005
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.rowY + row.implicitHeight + root.drawerGap * root.expandProg - 10 * (1 - root.expandProg)
    width: controls.implicitWidth
    height: controls.implicitHeight
    opacity: Math.max(0, Math.min(1, (root.expandProg - 0.12) / 0.72))
    scale: Math.max(0.75, 0.82 + 0.18 * root.expandProg)

    RowLayout {
      id: controls
      anchors.centerIn: parent
      spacing: Tk.spacing.medium

      // Each row is a little wider than its buttons, for the bulge of a
      // pressed one; the filled button takes it up.
      ButtonRow {
        visible: root.showFocus && root.cfg.showFocusControls
        Layout.preferredWidth: implicitWidth + (mediaButtons.visible ? 16 : 24)
        Layout.preferredHeight: implicitHeight
        spacing: Tk.spacing.extraSmall

        IconButton {
          fillWidth: true
          icon: FocusTimer.running ? "pause" : "play_arrow"
          checked: FocusTimer.running
          shapeMorph: true
          onClicked: FocusTimer.toggle()
        }
        IconButton { type: "tonal"; icon: "more_time"; shapeMorph: true; disabled: FocusTimer.stopwatch; onClicked: FocusTimer.extend(5) }
        IconButton { type: "tonal"; icon: FocusTimer.phase === "focus" ? "coffee" : "skip_next"; shapeMorph: true; onClicked: FocusTimer.skip() }
        IconButton {
          visible: FocusTimer.phase === "focus" && FocusTimer.subjects.length > 0
          type: "tonal"
          icon: "sell"
          shapeMorph: true
          onClicked: FocusTimer.cycleSubject()
        }
        IconButton { type: "tonal"; icon: "restart_alt"; shapeMorph: true; onClicked: FocusTimer.reset() }
      }

      ButtonRow {
        id: mediaButtons
        visible: root.showMedia && root.cfg.showMediaControls
        Layout.preferredWidth: implicitWidth + 24
        Layout.preferredHeight: implicitHeight
        spacing: Tk.spacing.extraSmall

        IconButton {
          type: "tonal"
          icon: "skip_previous"
          shapeMorph: true
          disabled: !root.player || !root.player.canGoPrevious
          onClicked: root.player.previous()
        }
        IconButton {
          fillWidth: true
          icon: root.playing ? "pause" : "play_arrow"
          checked: root.playing
          shapeMorph: true
          disabled: !root.player || !root.player.canTogglePlaying
          onClicked: root.player.togglePlaying()
        }
        IconButton {
          type: "tonal"
          icon: "skip_next"
          shapeMorph: true
          disabled: !root.player || !root.player.canGoNext
          onClicked: root.player.next()
        }
      }
    }
  }
}
