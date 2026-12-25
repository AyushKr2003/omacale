import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../core/LyricsModel.js" as LM

// Port of the fork's modules/background/DesktopLyrics.qml and lyrics/*.qml
// using Omacale's Sys.lyrics (word- or line-synced from scripts/lyrics.py).
// Lines without word/karaoke data keep the lightweight line-synced delegate.
// Difference: no frosted surface; the box keeps a stable height. Its popover
// is widgets/LyricsEditor.qml.
Item {
  id: root

  property bool coveredFullscreen: false
  property bool coveredTiled: false
  property bool editing: false
  property bool suppressed: false

  readonly property var cfg: Config.o.background.desktopLyrics
  readonly property var opts: cfg.options
  readonly property var player: Sys.player
  readonly property bool playing: !!player && !!player.isPlaying
  readonly property real playbackRate: player && isFinite(player.rate) && player.rate > 0 ? player.rate : 1.0

  readonly property string lyricsStyle: LM.resolveStyle(cfg.style)
  readonly property var spec: LM.styleSpec(lyricsStyle)
  readonly property int lineCount: LM.resolveLineCount(opts.lineCount, lyricsStyle)
  readonly property int windowHalf: (lineCount - 1) >> 1
  readonly property int alignMode: LM.resolveAlignment(cfg.alignment)
  readonly property int qtAlign: alignMode === 0 ? Text.AlignLeft : (alignMode === 2 ? Text.AlignRight : Text.AlignHCenter)
  readonly property real lyricsScale: LM.resolveScale(cfg.scale)
  readonly property int boxW: Tk.px(LM.resolveWidth(cfg.width))
  readonly property int boxH: Tk.px(LM.boxHeight(lineCount, lyricsScale, lyricsStyle))

  readonly property bool bgEnabled: !!cfg.background.enabled
  readonly property bool shadowEnabled: !!cfg.shadow.enabled
  readonly property real shadowOpacity: cfg.shadow.opacity
  readonly property real shadowBlur: cfg.shadow.blur
  readonly property bool invertColors: !!cfg.invertColors
  readonly property bool showDots: opts.showInstrumentalDots !== false
  readonly property bool lineSyncedSweep: !!opts.lineSyncedSweep
  readonly property bool fadeEdges: opts.fadeEdges !== false
  readonly property bool wordLift: opts.wordLift !== false
  readonly property bool depthBlur: opts.depthBlur !== false
  readonly property bool showBackingVocals: opts.showBackingVocals !== false
  readonly property bool duetOppositeAlign: opts.duetOppositeAlign !== false
  readonly property string secondaryTextMode: String(opts.secondaryTextMode || "auto")
  readonly property real glowStrength: spec.glowStrength
  readonly property int fontWght: LM.resolveWeight(opts.fontWeight)

  readonly property bool useLightSet: Colours.light ? !invertColors : invertColors
  readonly property color safePrimary: useLightSet ? Colours.m3primaryContainer : Colours.m3primary
  readonly property color safeSecondary: useLightSet ? Colours.m3secondaryContainer : Colours.m3secondary
  readonly property color safeTertiary: useLightSet ? Colours.m3tertiaryContainer : Colours.m3tertiary
  readonly property color safeOnSurface: invertColors ? Colours.m3inverseOnSurface : Colours.m3onSurface

  // A colour picked by role is that colour, whatever the style and inverting.
  function picked(role, auto) { return role && role !== "auto" && Colours["m3" + role] ? Colours["m3" + role] : auto }
  readonly property color activeCol: picked(opts.activeColor, roleCol(spec.activeRole))
  readonly property color unsungCol: picked(opts.unsungColor, Qt.alpha(roleCol(spec.unsungRole), spec.unsungAlpha))
  readonly property color inactiveCol: picked(opts.inactiveColor, Qt.alpha(roleCol(spec.inactiveRole), spec.inactiveAlpha))
  readonly property color glowCol: lyricsStyle === "minimal" || lyricsStyle === "editorial" ? safePrimary : activeCol
  readonly property string family: opts.fontFamily === "clock" ? Tk.clock : opts.fontFamily === "mono" ? Tk.mono : Tk.sans
  readonly property real anchorAt: LM.anchorRatio(opts.verticalAnchor, lineCount)

  readonly property real activePt: tokenPt(spec.activeToken) * spec.activeMul * lyricsScale
  readonly property real inactivePt: tokenPt(spec.inactiveToken) * spec.inactiveMul * lyricsScale
  readonly property int padH: Tk.px(Math.round((bgEnabled ? 28 : 26) * lyricsScale))
  readonly property int padV: Tk.px(Math.round((bgEnabled ? 16 : 12) * lyricsScale))
  readonly property int lineGap: Tk.px(Math.round(spec.spacing * lyricsScale))

  readonly property var displayLines: player && Sys.lyricsState === "ready" ? LM.buildDisplayLines(Sys.lyrics, showDots) : []
  readonly property bool hasLyrics: displayLines.length > 0
  readonly property bool showingPlaceholder: editing && !hasLyrics
  readonly property bool hiddenByWindow: !editing && ((cfg.autoHideFullscreen && coveredFullscreen) || (cfg.autoHideTiled && coveredTiled))
  readonly property bool shown: cfg.enabled && !suppressed && !hiddenByWindow && (hasLyrics || showingPlaceholder)
  readonly property bool live: shown && !editing && hasLyrics && playing && !GameMode.enabled

  property real smoothPos: 0
  property real _lastRawPos: -1
  property bool _polling: false

  readonly property bool songWordSynced: Sys.lyricsSync === "word"
  readonly property int activeIndex: LM.findIndex(displayLines, smoothPos, songWordSynced ? 0.02 : LM.LINE_LEAD)
  readonly property int scrollIndex: displayLines.length ? Math.max(0, Math.min(displayLines.length - 1, activeIndex < 0 ? 0 : activeIndex)) : 0
  readonly property var currentLine: activeIndex >= 0 && activeIndex < displayLines.length ? displayLines[activeIndex] : null
  readonly property bool currentIsInst: !!(currentLine && currentLine.isInstrumental)
  readonly property bool currentIsWord: !!(currentLine && (currentLine.isWordSynced || (currentLine.bgGroups && currentLine.bgGroups.length > 0)))
  readonly property real activeSweep: currentLine ? LM.sweepProgress(currentLine, smoothPos) : 0
  readonly property bool continuous: live && (lineSyncedSweep || currentIsInst || currentIsWord)

  implicitWidth: boxW
  implicitHeight: boxH
  opacity: shown ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { Anim { type: "effects" } }

  function roleCol(role) {
    if (role === "primary") return safePrimary
    if (role === "secondary") return safeSecondary
    if (role === "tertiary") return safeTertiary
    return safeOnSurface
  }
  function tokenPt(name) {
    if (name === "headlineSmall") return Tk.headline.small
    if (name === "bodyLarge") return Tk.body.large
    if (name === "bodyMedium") return Tk.body.medium
    return Tk.title.medium
  }
  function mixCol(c1, c2, t) {
    const k = Math.max(0, Math.min(1, t))
    return Qt.rgba(c1.r + (c2.r - c1.r) * k, c1.g + (c2.g - c1.g) * k, c1.b + (c2.b - c1.b) * k, c1.a + (c2.a - c1.a) * k)
  }
  function snapToPlayer() {
    const p = root.player
    const raw = p ? Number(p.position) : 0
    _lastRawPos = -1
    smoothPos = isFinite(raw) ? raw : 0
    Qt.callLater(() => { if (lyricList.count > 0) lyricList.positionViewAtIndex(root.scrollIndex, root.anchorAt < 0.5 ? ListView.Beginning : root.anchorAt > 0.5 ? ListView.End : ListView.Center) })
  }
  function syncFromPlayer() {
    const p = root.player
    if (!p) return
    const next = LM.syncPosition(p.position, smoothPos, _lastRawPos, !!p.isPlaying, GameMode.enabled, continuous)
    _lastRawPos = next.lastRaw
    smoothPos = next.smooth
  }

  onDisplayLinesChanged: snapToPlayer()
  onPlayerChanged: snapToPlayer()
  onShownChanged: if (shown && !editing && player) {
    _polling = true
    player.positionChanged()
    _polling = false
    snapToPlayer()
  }
  Component.onCompleted: snapToPlayer()

  // A line due before the next reading changes on time, not at that reading.
  Timer {
    id: nextLine
    property real due: 0
    onTriggered: if (root.live) root.smoothPos = Math.max(root.smoothPos, due)
  }
  function timeNextLine() {
    const ms = continuous ? -1 : LM.nextLineIn(displayLines, activeIndex, smoothPos, playbackRate, poll.interval)
    if (ms < 0) return
    nextLine.due = smoothPos + ms / 1000 * playbackRate
    nextLine.interval = ms
    nextLine.restart()
  }

  Timer {
    id: poll
    running: root.live
    interval: Math.max(100, Config.o.services.mediaUpdateInterval)
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      const p = root.player
      if (!p) return
      root._polling = true
      p.positionChanged()
      root._polling = false
      root.syncFromPlayer()
      root.timeNextLine()
    }
  }

  FrameAnimation {
    running: root.continuous
    onTriggered: root.smoothPos += Math.min(0.1, Math.max(0, frameTime)) * root.playbackRate
  }

  Connections {
    target: root.player
    ignoreUnknownSignals: true
    function onIsPlayingChanged() { root.snapToPlayer() }
    function onPositionChanged() { if (!root._polling) root.syncFromPlayer() }
  }

  // Optional plate, with Hyprland's blur behind it (Bar.applyDesktopBlur).
  Loader {
    anchors.fill: parent
    active: root.bgEnabled
    sourceComponent: GlassPlate {
      style: root.cfg.surfaceStyle
      blurred: !GameMode.enabled
      strength: root.cfg.background.opacity
      least: 0.32
      radius: Tk.rounding.large * root.lyricsScale
      shadow: root.shadowEnabled
      shadowOpacity: root.shadowOpacity
      shadowBlur: root.shadowBlur / 2
      shadowOffset: 0
    }
  }

  // Placeholder while arranging with nothing to show.
  Rectangle {
    anchors.centerIn: parent
    visible: root.showingPlaceholder
    implicitWidth: Math.min(root.width - root.padH, phRow.implicitWidth + Tk.padding.large * 2)
    implicitHeight: phRow.implicitHeight + Tk.padding.medium * 2
    radius: Tk.rounding.large
    color: Colours.palette.m3surfaceContainer
    border.width: 1
    border.color: Colours.m3outlineVariant
    RowLayout {
      id: phRow
      anchors.centerIn: parent
      spacing: Tk.spacing.small
      MIcon { text: "lyrics"; size: Tk.iconSize.small; color: Colours.m3primary }
      MText { text: "Desktop lyrics"; font.pointSize: Tk.label.medium; weight: Font.Medium; color: Colours.m3onSurface }
    }
  }

  // Lyric lines. No Loaders inside the masked layer.
  Item {
    id: fadeBox
    anchors.fill: parent
    visible: root.hasLyrics
    clip: true
    layer.enabled: root.fadeEdges && root.lineCount > 1 && !GameMode.enabled && width > 0 && height > 0
    layer.effect: MultiEffect { maskEnabled: true; maskSource: fadeMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }

    Rectangle {
      id: fadeMask
      anchors.fill: parent
      visible: false
      layer.enabled: fadeBox.layer.enabled
      gradient: Gradient {
        GradientStop { position: 0.0; color: "transparent" }
        GradientStop { position: root.anchorAt < 0.5 ? 0.08 : root.lineCount >= 5 ? 0.15 : 0.20; color: "white" }
        GradientStop { position: root.anchorAt > 0.5 ? 0.92 : root.lineCount >= 5 ? 0.85 : 0.80; color: "white" }
        GradientStop { position: 1.0; color: "transparent" }
      }
    }

    MListView {
      id: lyricList
      anchors.fill: parent
      anchors.leftMargin: root.padH
      anchors.rightMargin: root.padH
      anchors.topMargin: root.padV
      anchors.bottomMargin: root.padV
      displayMarginBeginning: root.padV
      displayMarginEnd: root.padV
      interactive: false
      model: root.displayLines
      currentIndex: root.scrollIndex
      spacing: root.lineGap
      highlightRangeMode: ListView.StrictlyEnforceRange
      // The current row's height, read a step late: bound directly, moving
      // the view changes the row it depends on.
      property real currentH: 0
      readonly property real wantedH: currentItem ? currentItem.height : 0
      function recentre() { currentH = wantedH }
      onWantedHChanged: Qt.callLater(recentre)
      preferredHighlightBegin: Math.round(height * root.anchorAt - currentH / 2)
      preferredHighlightEnd: Math.round(height * root.anchorAt + currentH / 2)
      highlightMoveDuration: GameMode.enabled ? 0 : Tk.durations.defaultSpatial
      highlightMoveVelocity: -1

      delegate: Item {
        id: slot
        required property var modelData
        required property int index

        readonly property bool isInst: !!modelData.isInstrumental
        readonly property bool hasWords: !isInst && Boolean(modelData.isWordSynced && modelData.groups && modelData.groups.length > 0)
        readonly property bool hasBg: !isInst && root.showBackingVocals && String(modelData.bgText || "").trim() !== ""
        readonly property bool hasSecondary: !isInst && root.secondaryTextMode !== "off" && (
          root.secondaryTextMode === "translation" ? String(modelData.translation || "").trim() !== "" :
          root.secondaryTextMode === "romanization" ? String(modelData.romanization || "").trim() !== "" :
          (String(modelData.translation || "").trim() !== "" || String(modelData.romanization || "").trim() !== "")
        )
        readonly property bool isKaraoke: hasWords || hasBg || hasSecondary || (!isInst && root.duetOppositeAlign && Boolean(modelData.oppositeTurn))
        readonly property bool isCur: root.activeIndex >= 0 ? index === root.activeIndex : (root.lineCount === 1 && index === 0)
        readonly property int dist: index - (root.activeIndex >= 0 ? root.activeIndex : 0)
        readonly property int karaokeDist: root.activeIndex >= 0 ? dist : index + 1
        readonly property bool inWin: Math.abs(dist) <= root.windowHalf
        readonly property bool sweeping: !isInst && !isKaraoke && isCur && root.activeIndex >= 0 && root.lineSyncedSweep && !GameMode.enabled
        readonly property real targetOpacity: {
          if (root.lineCount === 1 && root.activeIndex < 0) return index === 0 ? 0.6 : 0.0
          return LM.lineOpacity(dist, root.lyricsStyle, root.lineCount)
        }
        readonly property real targetScale: LM.inactiveScale(dist, root.activePt, root.inactivePt)
        readonly property bool hasGlow: isCur && root.activeIndex >= 0 && root.glowStrength > 0.05
        readonly property bool wantsLayer: !GameMode.enabled && !isInst && !isKaraoke && (hasGlow || (!root.bgEnabled && root.shadowEnabled && inWin))
        readonly property real textStartX: root.alignMode === 0 ? 0 : (root.alignMode === 2 ? Math.max(0, width - baseText.paintedWidth) : Math.max(0, (width - baseText.paintedWidth) / 2))
        readonly property real dotProg: !isInst ? 0 : (dist < 0 ? 1 : (dist > 0 ? 0 : LM.dotsProgress(modelData, root.smoothPos)))
        readonly property int dotSz: Math.max(Tk.px(4), Tk.px(Math.round(8 * root.lyricsScale)))

        width: lyricList.width
        height: Math.max(1, isInst ? Math.round(dotSz * 1.8) : (isKaraoke ? karaokeLine.implicitHeight : baseText.implicitHeight))
        opacity: isKaraoke ? (root.lineCount === 1 && !isCur ? 0.0 : 1.0) : targetOpacity
        scale: isKaraoke ? 1.0 : targetScale
        transformOrigin: root.alignMode === 0 ? Item.Left : (root.alignMode === 2 ? Item.Right : Item.Center)

        Behavior on opacity { enabled: !GameMode.enabled && !slot.isKaraoke; Anim { type: "effects" } }
        Behavior on scale { enabled: !GameMode.enabled && !slot.isKaraoke; Anim { type: "spatial" } }

        // Word-synced karaoke line (and rich lines with backing vocals/subtitles/duet).
        KaraokeLine {
          id: karaokeLine
          visible: slot.isKaraoke
          width: slot.width
          lineData: slot.modelData
          currentTime: root.smoothPos
          distance: slot.karaokeDist
          stylePreset: root.lyricsStyle
          alignment: root.alignMode
          duetOppositeAlign: root.duetOppositeAlign
          fontFamily: root.family
          activePointSize: root.activePt
          inactivePointSize: root.inactivePt
          fontWeight: root.fontWght
          activeColor: root.activeCol
          unsungColor: root.unsungCol
          inactiveColor: root.inactiveCol
          glowColor: root.glowCol
          glowStrength: root.glowStrength
          wordLift: root.wordLift
          depthBlur: root.depthBlur
          showBackingVocals: root.showBackingVocals
          secondaryTextMode: root.secondaryTextMode
          lineSyncedSweep: root.lineSyncedSweep
          lyricsScale: root.lyricsScale
          maxWidth: slot.width
          textShadowEnabled: !root.bgEnabled && root.shadowEnabled
          textShadowOpacity: root.shadowOpacity
          textShadowBlur: root.shadowBlur
          inRenderWindow: slot.inWin
        }

        // Text line + optional horizontal sweep overlay on the active line.
        Item {
          id: textWrap
          visible: !slot.isInst && !slot.isKaraoke
          width: slot.width
          height: baseText.implicitHeight
          layer.enabled: slot.wantsLayer && width > 0 && height > 0
          layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: slot.hasGlow ? root.glowCol : Colours.m3shadow
            shadowOpacity: slot.hasGlow ? Math.min(0.95, root.glowStrength * (root.lyricsStyle === "neon" ? 0.90 : 0.65)) : Math.min(0.65, root.shadowOpacity * 0.65)
            shadowBlur: slot.hasGlow ? Math.min(0.92, 0.34 + root.glowStrength * 0.50) : Math.max(0.15, Math.min(0.75, root.shadowBlur * 0.65))
            shadowVerticalOffset: slot.hasGlow ? 0 : Tk.px(2)
            autoPaddingEnabled: true
          }

          MText {
            id: baseText
            width: textWrap.width
            text: slot.isInst ? "" : String(slot.modelData.text || "")
            wrapMode: Text.WordWrap
            horizontalAlignment: root.qtAlign
            font.family: root.family
            font.pointSize: root.activePt
            weight: root.fontWght
            color: slot.sweeping ? root.unsungCol : (slot.isCur && root.activeIndex >= 0 ? root.activeCol : root.inactiveCol)
          }

          // One clip per wrapped row, filled one after the other. A fixed
          // count: nothing is created inside the masked layer as lines change.
          Repeater {
            model: 6
            Item {
              id: row
              required property int index
              readonly property int rows: Math.max(1, Math.min(6, baseText.lineCount))
              visible: slot.sweeping && index < rows
              clip: true
              x: slot.textStartX
              y: index * baseText.implicitHeight / rows
              width: visible ? Math.round(baseText.paintedWidth * Math.max(0, Math.min(1, root.activeSweep * rows - index))) : 0
              height: baseText.implicitHeight / rows
              MText {
                x: -slot.textStartX
                y: -row.y
                width: baseText.width
                text: baseText.text
                wrapMode: Text.WordWrap
                horizontalAlignment: root.qtAlign
                font.family: root.family
                font.pointSize: root.activePt
                weight: root.fontWght
                color: root.activeCol
              }
            }
          }
        }

        // Pulsing dots for blank-line / intro instrumental gaps.
        Row {
          visible: slot.isInst
          anchors.verticalCenter: parent.verticalCenter
          x: root.alignMode === 0 ? 0 : (root.alignMode === 2 ? Math.max(0, slot.width - width) : Math.round((slot.width - width) / 2))
          spacing: slot.dotSz
          Repeater {
            model: 3
            Rectangle {
              required property int index
              readonly property real fill: LM.dotFill(slot.dotProg, index)
              readonly property real pulse: slot.isCur && root.live ? 0.07 * Math.sin(slot.dotProg * Math.PI * 8.0 - index * 1.15) : 0
              width: slot.dotSz
              height: slot.dotSz
              radius: slot.dotSz / 2
              color: root.mixCol(root.unsungCol, root.activeCol, fill)
              opacity: (slot.isCur ? 1.0 : 0.35) * (0.45 + 0.55 * fill)
              scale: 0.86 + 0.24 * fill + pulse
            }
          }
        }
      }
    }
  }
}
