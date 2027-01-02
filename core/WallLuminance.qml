import QtQuick
import ".."
import "WallSeed.js" as WallSeed

// Caelestia Colours' ImageAnalyser (plugin/src/Caelestia/Images/imageanalyser.cpp):
// the wallpaper's mean luminance, from a copy scaled to fit 128px, feeds
// Colours.wallLuminance, and the same pixels give Colours.wallSeed
// (WallSeed.js) while the palette follows the wallpaper. Quickshell has no
// image analyser, so the image is drawn into this invisible Canvas and read
// back. It needs a window to paint in, so ScreenScope hosts one. Only sampled
// while one of the two is used: Colours.layer needs the luminance only with
// transparency on.
Canvas {
  id: root

  readonly property int rescaleSize: 128
  // The applied wallpaper, never a picker's preview (see Wallpapers). A video
  // has no still to analyse.
  readonly property string path: Wallpapers.watched ? Wallpapers.currentWall : ""
  readonly property bool video: Wallpapers.isVideo(path)
  readonly property string url: path && !video ? Wallpapers.url(path) : ""

  width: rescaleSize
  height: rescaleSize
  opacity: 0
  enabled: false
  renderTarget: Canvas.Image
  renderStrategy: Canvas.Immediate

  // Nothing to read: the seed falls back to the theme's accent, the luminance
  // keeps its last value.
  function unreadable() { if (Colours.followWallpaper) Colours.setWallSeed("") }
  onVideoChanged: if (video) unreadable()
  // Following was turned on with the wallpaper already sampled for its luminance.
  Connections {
    target: Colours
    function onFollowWallpaperChanged() {
      if (!Colours.followWallpaper) return
      if (root.video) root.unreadable()
      else root.requestPaint()
    }
  }

  // The Canvas draws from its own copy of the image (loadImage); this one,
  // decoded at the analyser's size, only gives the scaled dimensions (both
  // sourceSize dimensions set keeps the aspect ratio).
  Image {
    id: img
    visible: false
    asynchronous: true
    cache: false
    source: root.url
    sourceSize.width: root.rescaleSize
    sourceSize.height: root.rescaleSize
    onStatusChanged: {
      if (status === Image.Ready) root.requestPaint()
      else if (status === Image.Error) root.unreadable()
    }
  }
  property string loaded: ""
  onUrlChanged: {
    if (loaded) unloadImage(loaded)
    loaded = url
    if (url) loadImage(url)
  }
  onImageLoaded: requestPaint()

  // Drawn in onPaint, read back once the frame has been flushed. `painted`
  // also fires for frames that drew nothing new, hence the pending flag.
  property int drawnW: 0
  property int drawnH: 0
  property bool pending: false
  onPaint: {
    const ctx = getContext("2d")
    ctx.clearRect(0, 0, width, height)
    const w = Math.min(width, img.implicitWidth), h = Math.min(height, img.implicitHeight)
    drawnW = drawnH = 0
    if (img.status !== Image.Ready || !isImageLoaded(url) || w < 1 || h < 1) return
    ctx.drawImage(url, 0, 0, w, h)
    drawnW = w
    drawnH = h
    pending = true
  }
  onPainted: {
    if (!pending) return
    pending = false
    const data = getContext("2d").getImageData(0, 0, drawnW, drawnH).data
    let total = 0, count = 0
    for (let i = 0; i < data.length; i += 4) {
      if (data[i + 3] === 0) continue
      const r = data[i] / 255, g = data[i + 1] / 255, b = data[i + 2] / 255
      total += Math.sqrt(0.299 * r * r + 0.587 * g * g + 0.114 * b * b)
      count++
    }
    Colours.wallLuminance = count ? total / count : 0
    if (Colours.followWallpaper) Colours.setWallSeed(WallSeed.fromPixels(data))
  }
}
