import QtQuick
import Quickshell.Hyprland
import "../.."

// The fork's notch (caelestia_fork_vacuited modules/notch/Wrapper.qml): when
// the pill is out, and whether its controls are. ScreenScope places it and
// draws its shape (r10); NotchPill is what is in it.
Item {
  id: root

  // The Hyprland monitor it is on.
  property var monitor: null
  // Something of ours is where it would be, or a window is fullscreen.
  property bool blocked: false
  // How far away it is (ScreenScope's), 0 out to 1 gone.
  property real off: 1
  // Minimum collapsed height when sitting inline in a top bar.
  property int minCollapsedHeight: 0

  readonly property var cfg: Config.o.notch
  readonly property var player: Sys.recentPlayer
  // An idle browser is on MPRIS with nothing to say: not a track.
  readonly property bool hasRecent: !!player && !!player.trackTitle
  readonly property bool playing: hasRecent && player.isPlaying

  // A track or the timer's phase has just changed: out for showDuration even
  // where the standing notch is off.
  property bool announced: false
  property bool expanded: false

  // No tiled window on the workspace (floating ones don't count).
  readonly property bool emptyWorkspace: {
    const ws = monitor ? monitor.activeWorkspace : null
    return !ws || ws.toplevels.values.every(t => t.lastIpcObject && t.lastIpcObject.floating)
  }
  readonly property bool wanted: emptyWorkspace ? cfg.showOnEmptyWorkspace : cfg.showWithWindows
  readonly property bool showMedia: hasRecent && ((playing && announced) || cfg.showMusic)
  readonly property bool showFocus: cfg.showFocus && FocusTimer.active
  readonly property bool hasControls: cfg.expandMode !== "none" && ((showMedia && cfg.showMediaControls) || (showFocus && cfg.showFocusControls))
  readonly property bool standing: wanted && (cfg.showClock || showFocus || (cfg.showMusic && hasRecent))

  readonly property bool shown: cfg.enabled && !blocked
    && (standing || (announced && (playing || showFocus)) || (expanded && hasControls))
  onShownChanged: if (!shown) expanded = false
  onHasControlsChanged: if (!hasControls) expanded = false

  readonly property string trackKey: hasRecent ? player.trackArtist + "\u0001" + player.trackTitle : ""
  onTrackKeyChanged: {
    if (!trackKey || !playing) return
    announced = true
    announceTimer.restart()
  }
  Connections {
    target: FocusTimer
    function onPhaseEvent() {
      if (!root.cfg.showFocus) return
      root.announced = true
      announceTimer.restart()
    }
  }
  Timer { id: announceTimer; interval: root.cfg.showDuration; onTriggered: root.announced = false }

  implicitWidth: pill.item ? pill.item.implicitWidth : 0
  implicitHeight: pill.item ? pill.item.implicitHeight : 0
  clip: true

  // Kept while the notch is on, hidden or not, as the fork's: ScreenScope reads
  // its size to tell whether a popout is over it, which must not change by
  // hiding it. Hidden (`live` off), nothing in it runs.
  Loader {
    id: pill
    anchors.fill: parent
    active: root.cfg.enabled || root.off < 1
    sourceComponent: NotchPill {
      cfg: root.cfg
      player: root.player
      live: root.shown && !GameMode.enabled
      showMedia: root.showMedia
      showFocus: root.showFocus
      showClock: root.cfg.showClock
      compact: root.cfg.alwaysCompact || (!root.emptyWorkspace && root.cfg.compactWithWindows)
      expanded: root.expanded && root.hasControls
      minCollapsedHeight: root.minCollapsedHeight
    }
  }
}
