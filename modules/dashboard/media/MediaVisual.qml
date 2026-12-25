import QtQuick
import QtQuick.Effects
import "../../.."

// Shared visual for the dashboard Media card and (with dashboard.mediaVisuals)
// the Media tab: the bongo cat, optionally tinted in primary, or MediaShape.
Item {
  id: root

  property bool active: false
  readonly property bool playing: !!(Sys.player && Sys.player.isPlaying)
  readonly property bool live: active && playing && visible
  readonly property bool useShapes: !!Config.o.dashboard.mediaShapes
  readonly property bool tintGif: !!Config.o.dashboard.gifColour

  AnimatedImage {
    id: gif
    anchors.fill: parent
    // The fork's paths.mediaGif: a picture of the user's own, else the cat.
    source: Config.o.dashboard.mediaGifPath ? "file://" + Config.o.dashboard.mediaGifPath : Qt.resolvedUrl("../../../assets/bongocat.gif")
    playing: root.live && !root.useShapes
    fillMode: AnimatedImage.PreserveAspectFit
    visible: !root.useShapes
    layer.enabled: root.tintGif && !root.useShapes
    layer.effect: MultiEffect {
      colorization: 1
      colorizationColor: Colours.m3primary
    }
  }

  Loader {
    anchors.fill: parent
    active: root.useShapes
    visible: active
    sourceComponent: MediaShape {
      active: root.live
    }
  }
}
