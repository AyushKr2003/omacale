import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../core/WidgetGrid.js" as G

// The fork's widgets/StickerWidget.qml: no plate behind a loaded sticker,
// using WidgetLayer's shared FileDialog (never QtQuick.Dialogs).
// Local files only; no drag-and-drop from outside the shell.
Item {
  id: root
  property var card

  readonly property var opts: card && card.entry && card.entry.options ? card.entry.options : ({})
  readonly property string rawPath: String(opts.path || "")
  readonly property string sourceUrl: G.fileUrl(rawPath, Quickshell.env("HOME"))
  readonly property bool isGif: /\.gif$/i.test(sourceUrl)
  readonly property bool live: !!card && !!card.host && card.host.shown && visible
  readonly property int baseSize: card ? G.clampSize("sticker", opts.size) : 196
  readonly property int decodeCap: baseSize <= 256 ? 512 : 1024
  readonly property bool imageFailed: sourceUrl !== "" && (isGif ? gifImg.status === AnimatedImage.Error : mainImg.status === Image.Error)
  readonly property bool needsFile: sourceUrl === "" || imageFailed
  readonly property string pickTitle: "Choose sticker"

  readonly property color plate: {
    if (!card) return Colours.palette.m3surfaceContainer
    if (card.material) return Colours.palette.m3surfaceContainer
    const o = card.cfg.opacity
    return Qt.alpha(Colours.palette.m3surface, card.style === "blur" ? G.clamp(o * 0.85, 0.32, 0.85) : G.clamp(o * 0.68, 0.32, 0.72))
  }
  readonly property color rim: !card ? Colours.m3outlineVariant
    : Qt.alpha(card.material ? Colours.m3outlineVariant : Qt.tint(Colours.m3outlineVariant, Qt.alpha(Colours.m3onSurface, 0.24)), 0.55)

  // Empty / missing placeholder card
  Rectangle {
    anchors.fill: parent
    visible: !!root.card && root.needsFile
    radius: root.card ? Tk.rounding.extraLarge * G.clamp(root.card.s, 0.8, 1.25) : 0
    color: root.plate
    border.width: 1
    border.color: root.rim

    ColumnLayout {
      anchors.centerIn: parent
      width: Math.max(0, parent.width - (root.card ? root.card.pad * 2 : 0))
      spacing: root.card ? root.card.px(6) : 0
      MShape {
        Layout.alignment: Qt.AlignHCenter
        implicitSize: root.card ? root.card.px(44) : 0
        shape: "softBurst"
        color: root.card ? root.card.tone(root.imageFailed ? Colours.m3errorContainer : Colours.m3tertiaryContainer) : "transparent"
        MIcon {
          anchors.centerIn: parent
          text: root.imageFailed ? "broken_image" : "sentiment_satisfied"
          size: root.card ? root.card.pt(Tk.iconSize.medium) : 12
          color: root.imageFailed ? Colours.m3onErrorContainer : Colours.m3onTertiaryContainer
        }
      }
      MText {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        horizontalAlignment: Text.AlignHCenter
        text: root.imageFailed ? "Sticker missing" : "Add sticker"
        font.pointSize: root.card ? root.card.pt(Tk.label.medium) : 10
        weight: Font.DemiBold
        elide: Text.ElideRight
      }
    }
  }

  // Loaded sticker with no plate behind it
  Item {
    anchors.fill: parent
    visible: !!root.card && !root.needsFile
    scale: stickerHover.hovered && !!root.card && root.card.locked ? 1.05 : 1.0
    Behavior on scale { Anim { type: "fastSpatial" } }
    HoverHandler { id: stickerHover; enabled: !!root.card && root.card.locked }

    layer.enabled: !GameMode.enabled
    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Colours.m3shadow; shadowOpacity: 0.34; shadowBlur: 0.45; shadowVerticalOffset: 4 }

    Image {
      id: mainImg
      anchors.fill: parent
      visible: !root.isGif
      source: !root.isGif ? root.sourceUrl : ""
      sourceSize: Qt.size(root.decodeCap, root.decodeCap)
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      smooth: true
      mipmap: true
    }
    AnimatedImage {
      id: gifImg
      anchors.fill: parent
      visible: root.isGif
      source: root.isGif ? root.sourceUrl : ""
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      playing: visible && root.live && !GameMode.enabled
    }
  }
}
