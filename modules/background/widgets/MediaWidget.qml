import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import "../../.."

// The fork's widgets/MediaWidget.qml, on Sys.recentPlayer and CoverArt.
// Its visualiser bars and album-art backdrop aren't here; lyrics show only
// when Sys.player is the same player.
Item {
  id: root
  property var card
  readonly property var player: Sys.recentPlayer
  readonly property bool hasTrack: !!player && (player.trackTitle || "") !== ""
  readonly property bool playing: hasTrack && !!player.isPlaying
  readonly property string artUrl: hasTrack && player.trackArtUrl ? player.trackArtUrl : ""
  readonly property real len: hasTrack && player.length > 0 && player.length <= 2147483647 ? player.length : 0
  readonly property real pos: hasTrack && player.position >= 0 ? player.position : 0
  readonly property real ratio: len > 0 ? Math.max(0, Math.min(1, pos / len)) : 0
  readonly property bool canSeek: hasTrack && !!player.canSeek && len > 0
  readonly property bool live: !!card && !!card.host && card.host.shown && visible
  readonly property int lyricIdx: hasTrack && player === Sys.player && Sys.lyricsState === "ready" ? Sys.lyricIndexAt(pos) : -1
  readonly property string lyricLine: lyricIdx >= 0 && lyricIdx < Sys.lyrics.length ? (Sys.lyrics[lyricIdx].text || "") : ""
  function fmtTime(s) {
    if (!s || s < 0 || isNaN(s)) return "0:00"
    const t = Math.floor(s), m = Math.floor(t / 60), r = t % 60
    return m + ":" + (r < 10 ? "0" : "") + r
  }
  function seek(v) {
    if (!canSeek) return
    player.position = Math.max(0, Math.min(1, v)) * len
    player.positionChanged()
  }

  Timer {
    interval: Config.o.services.mediaUpdateInterval
    repeat: true
    triggeredOnStart: true
    running: root.live && root.playing
    onTriggered: if (root.player) root.player.positionChanged()
  }

  component Line: MText { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small) }
  component Btn: IconButton { iconSize: root.card.pt(Tk.iconSize.small); padding: root.card.px(7); shapeMorph: true }
  component Seek: MSlider {
    Layout.fillWidth: true
    implicitHeight: root.card.px(10)
    value: root.ratio
    interactive: root.canSeek && root.card.locked
    fgColour: root.canSeek ? Colours.m3primary : Qt.alpha(Colours.m3onSurface, 0.38)
    bgColour: interactive ? root.card.track : Qt.alpha(Colours.m3onSurface, 0.16)
    wavy: root.live && root.playing && !GameMode.enabled
    animateWave: wavy
    waveFrequency: 5
    interactionOnMove: false
    onMoved: v => root.seek(v)
  }
  component Controls: ButtonRow {
    Layout.fillWidth: true
    spacing: root.card.px(4)
    Btn { type: "tonal"; icon: "skip_previous"; fillWidth: true; disabled: !root.hasTrack || !root.player.canGoPrevious; onClicked: root.player.previous() }
    Btn { fillWidth: true; icon: root.playing ? "pause" : "play_arrow"; checked: root.playing; disabled: !root.hasTrack || !root.player.canTogglePlaying; onClicked: root.player.togglePlaying() }
    Btn { type: "tonal"; icon: "skip_next"; fillWidth: true; disabled: !root.hasTrack || !root.player.canGoNext; onClicked: root.player.next() }
  }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "1x2" ? wide : root.card.size === "2x2" ? big : root.card.size === "1x3" ? strip : tile
  }

  Component {
    id: tile
    Item {
      id: tileItem
      readonly property real ringSide: root.card.px(root.card.shaped ? 68 : 78)
      ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        spacing: root.card.px(4)
        Item {
          Layout.alignment: Qt.AlignHCenter
          Layout.preferredWidth: tileItem.ringSide
          Layout.preferredHeight: tileItem.ringSide
          CircularProgress {
            anchors.fill: parent
            implicitSize: parent.width
            strokeWidth: Math.max(3, root.card.px(4))
            value: root.ratio
            wavy: root.live && root.playing && !GameMode.enabled
            wavePaused: !wavy
            fgColour: Colours.m3primary
            bgColour: root.card.track
          }
          CoverArt {
            anchors.centerIn: parent
            width: Math.round(parent.width * 0.74)
            height: width
            shapeName: "cookie12"
            source: root.artUrl
            playing: root.live && root.playing && !GameMode.enabled
          }
          Rectangle {
            anchors.centerIn: parent
            width: Math.round(parent.width * 0.38)
            height: width
            radius: width / 2
            color: root.card.tone(Colours.m3secondaryContainer, miniHover.hovered || !root.playing)
            opacity: !root.hasTrack || !root.playing || miniHover.hovered ? 1 : 0
            Behavior on opacity { Anim { type: "fastEffects" } }
            MIcon { anchors.centerIn: parent; text: root.playing ? "pause" : "play_arrow"; size: root.card.pt(Tk.iconSize.small); color: Colours.m3onSecondaryContainer }
          }
          HoverHandler { id: miniHover; enabled: root.card.locked }
          StateLayer { enabled: root.card.locked && root.hasTrack && !!root.player.canTogglePlaying; radius: width / 2; onClicked: root.player.togglePlaying() }
        }
        Line { horizontalAlignment: Text.AlignHCenter; text: root.hasTrack ? root.player.trackTitle : "Nothing playing"; font.pointSize: root.card.pt(Tk.label.medium); weight: Font.DemiBold }
      }
    }
  }
  Component {
    id: wide
    RowLayout {
      spacing: root.card.px(12)
      CoverArt {
        Layout.preferredWidth: root.card.px(88)
        Layout.preferredHeight: root.card.px(88)
        Layout.alignment: Qt.AlignVCenter
        shapeName: "cookie12"
        source: root.artUrl
        playing: root.live && root.playing && !GameMode.enabled
      }
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.fillHeight: true
        spacing: root.card.px(4)
        Line { text: root.hasTrack ? root.player.trackTitle : "Nothing playing"; font.pointSize: root.card.pt(Tk.title.small); weight: Font.Bold }
        Line { text: root.hasTrack ? (root.player.trackArtist || "Unknown artist") : "Play some music"; font.pointSize: root.card.pt(Tk.label.medium); color: Colours.m3onSurfaceVariant }
        Item { Layout.fillHeight: true }
        Seek { Layout.bottomMargin: root.card.px(6) }
        Controls {}
      }
    }
  }
  Component {
    id: big
    ColumnLayout {
      spacing: root.card.px(10)
      RowLayout {
        Layout.fillWidth: true
        spacing: root.card.px(12)
        Item {
          Layout.preferredWidth: root.card.px(102)
          Layout.preferredHeight: root.card.px(102)
          CircularProgress {
            anchors.fill: parent
            implicitSize: parent.width
            strokeWidth: Math.max(3, root.card.px(5))
            value: root.ratio
            wavy: root.live && root.playing && !GameMode.enabled
            wavePaused: !wavy
            fgColour: Colours.m3primary
            bgColour: root.card.track
          }
          CoverArt {
            anchors.centerIn: parent
            width: root.card.px(78)
            height: width
            shapeName: "cookie12"
            source: root.artUrl
            playing: root.live && root.playing && !GameMode.enabled
          }
        }
        ColumnLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.card.px(3)
          MText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: root.hasTrack ? root.player.trackTitle : "Nothing playing"
            font.pointSize: root.card.pt(Tk.title.medium)
            weight: Font.Bold
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.WordWrap
          }
          Line { text: root.hasTrack ? (root.player.trackArtist || "Unknown artist") : "Play some music"; font.pointSize: root.card.pt(Tk.body.small); color: Colours.m3onSurfaceVariant }
          Line { visible: root.hasTrack && (root.player.trackAlbum || "") !== ""; text: root.hasTrack ? (root.player.trackAlbum || "") : ""; color: Qt.alpha(Colours.m3onSurfaceVariant, 0.8) }
        }
      }
      Rectangle {
        visible: root.lyricLine !== ""
        Layout.fillWidth: true
        implicitHeight: root.card.px(30)
        radius: height / 2
        color: root.card.tone(Colours.m3secondaryContainer)
        MText {
          anchors.centerIn: parent
          width: Math.max(0, parent.width - root.card.px(20))
          horizontalAlignment: Text.AlignHCenter
          text: root.lyricLine
          font.pointSize: root.card.pt(Tk.label.medium)
          color: Colours.m3onSecondaryContainer
          elide: Text.ElideRight
        }
      }
      Item { Layout.fillHeight: true }
      ColumnLayout {
        Layout.fillWidth: true
        spacing: root.card.px(2)
        Seek {}
        RowLayout {
          Layout.fillWidth: true
          MText { text: root.fmtTime(root.pos); font.pointSize: root.card.pt(Tk.label.small); color: Colours.m3onSurfaceVariant }
          Item { Layout.fillWidth: true }
          MText { text: root.len > 0 ? root.fmtTime(root.len) : "--:--"; font.pointSize: root.card.pt(Tk.label.small); color: Colours.m3onSurfaceVariant }
        }
      }
      ButtonRow {
        Layout.fillWidth: true
        spacing: root.card.px(4)
        Btn { type: "tonal"; toggle: true; icon: "shuffle"; fillWidth: true; checked: root.hasTrack && !!root.player.shuffle; disabled: !root.hasTrack || !root.player.shuffleSupported; onClicked: root.player.shuffle = !root.player.shuffle }
        Btn { type: "tonal"; icon: "skip_previous"; fillWidth: true; disabled: !root.hasTrack || !root.player.canGoPrevious; onClicked: root.player.previous() }
        Btn { fillWidth: true; icon: root.playing ? "pause" : "play_arrow"; checked: root.playing; disabled: !root.hasTrack || !root.player.canTogglePlaying; onClicked: root.player.togglePlaying() }
        Btn { type: "tonal"; icon: "skip_next"; fillWidth: true; disabled: !root.hasTrack || !root.player.canGoNext; onClicked: root.player.next() }
        Btn {
          type: "tonal"; toggle: true; fillWidth: true
          icon: root.hasTrack && root.player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
          checked: root.hasTrack && root.player.loopState !== MprisLoopState.None
          disabled: !root.hasTrack || !root.player.loopSupported
          onClicked: {
            const l = root.player.loopState
            root.player.loopState = l === MprisLoopState.None ? MprisLoopState.Track : l === MprisLoopState.Track ? MprisLoopState.Playlist : MprisLoopState.None
          }
        }
      }
    }
  }
  Component {
    id: strip
    RowLayout {
      spacing: root.card.px(14)
      CoverArt {
        Layout.preferredWidth: root.card.px(88)
        Layout.preferredHeight: root.card.px(88)
        Layout.alignment: Qt.AlignVCenter
        shapeName: "cookie12"
        source: root.artUrl
        playing: root.live && root.playing && !GameMode.enabled
      }
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.px(4)
        Line { text: root.hasTrack ? root.player.trackTitle : "Nothing playing"; font.pointSize: root.card.pt(Tk.title.medium); weight: Font.Bold }
        Line {
          text: !root.hasTrack ? "Play some music"
            : (root.player.trackArtist || "Unknown artist") + ((root.player.trackAlbum || "") !== "" ? " · " + root.player.trackAlbum : "")
          font.pointSize: root.card.pt(Tk.label.medium)
          color: Colours.m3onSurfaceVariant
        }
        Line { visible: root.lyricLine !== ""; text: root.lyricLine; font.pointSize: root.card.pt(Tk.body.small); color: Colours.m3primary }
        RowLayout {
          Layout.fillWidth: true
          spacing: root.card.px(6)
          MText { text: root.fmtTime(root.pos); font.pointSize: root.card.pt(Tk.label.small); color: Colours.m3onSurfaceVariant }
          Seek {}
          MText { text: root.len > 0 ? root.fmtTime(root.len) : "--:--"; font.pointSize: root.card.pt(Tk.label.small); color: Colours.m3onSurfaceVariant }
        }
      }
      Controls { Layout.fillWidth: false; Layout.preferredWidth: root.card.px(124); Layout.alignment: Qt.AlignVCenter }
    }
  }
}
