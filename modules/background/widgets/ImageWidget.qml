import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../core/WidgetGrid.js" as G

// The fork's widgets/CustomImageWidget.qml, using WidgetLayer's shared
// FileDialog (never QtQuick.Dialogs) and Omacale's ShaderMaskEffect.
// Local files only; no drag-and-drop from outside the shell.
Item {
  id: root
  property var card

  readonly property var opts: card && card.entry && card.entry.options ? card.entry.options : ({})
  readonly property string rawPath: String(opts.path || "")
  readonly property string sourceUrl: G.fileUrl(rawPath, Quickshell.env("HOME"))
  readonly property bool isGif: /\.gif$/i.test(sourceUrl)
  readonly property string fitMode: opts.fitMode === "auto" ? "auto" : "shape"
  readonly property bool shaped: !!card && card.shaped && fitMode !== "auto"
  readonly property bool live: !!card && !!card.host && card.host.shown && visible
  readonly property int baseSize: card ? G.clampSize("customImage", opts.size) : 200
  readonly property int decodeCap: baseSize <= 256 ? 512 : 1024
  readonly property bool imageFailed: sourceUrl !== "" && (isGif ? gifImg.status === AnimatedImage.Error : mainImg.status === Image.Error)
  readonly property bool needsFile: sourceUrl === "" || imageFailed
  readonly property string pickTitle: "Choose image"

  readonly property real natW: isGif ? gifImg.implicitWidth : mainImg.implicitWidth
  readonly property real natH: isGif ? gifImg.implicitHeight : mainImg.implicitHeight
  readonly property real ratio: fitMode === "auto" && natW > 0 && natH > 0 ? G.clamp(natW / natH, 0.35, 2.8) : 0
  onRatioChanged: syncRatio()
  onCardChanged: syncRatio()
  onFitModeChanged: syncRatio()
  function syncRatio() {
    if (!root.card) return
    const prev = root.card.measured
    if (root.ratio <= 0) {
      if (prev) root.card.reportMeasured(null)
      return
    }
    if (prev && Math.abs((prev.ratio || 0) - root.ratio) < 0.01) return
    root.card.reportMeasured({ ratio: root.ratio })
  }

  readonly property color plate: {
    if (!card) return Colours.palette.m3surfaceContainer
    if (card.material) return Colours.palette.m3surfaceContainer
    const o = card.cfg.opacity
    return Qt.alpha(Colours.palette.m3surface, card.style === "blur" ? G.clamp(o * 0.85, 0.32, 0.85) : G.clamp(o * 0.68, 0.32, 0.72))
  }
  readonly property color rim: !card ? Colours.m3outlineVariant
    : Qt.alpha(card.material ? Colours.m3outlineVariant : Qt.tint(Colours.m3outlineVariant, Qt.alpha(Colours.m3onSurface, 0.24)), 0.55)
  readonly property real boxRadius: card ? Tk.rounding.extraLarge * G.clamp(card.s, 0.8, 1.25) : 0

  // Empty / missing placeholder plate
  Item {
    anchors.fill: parent
    visible: !!root.card && root.needsFile

    Rectangle {
      visible: !root.shaped
      anchors.fill: parent
      radius: root.boxRadius
      color: root.plate
      border.width: 1
      border.color: root.rim
    }
    MShape {
      visible: root.shaped
      anchors.fill: parent
      shape: root.shaped && root.card ? root.card.shape : "circle"
      color: root.plate
      strokeColor: root.rim
      strokeWidth: 1
    }
    ColumnLayout {
      anchors.centerIn: parent
      width: Math.max(0, parent.width - (root.card ? root.card.pad * 2 : 0))
      spacing: root.card ? root.card.px(6) : 0
      MShape {
        Layout.alignment: Qt.AlignHCenter
        implicitSize: root.card ? root.card.px(44) : 0
        shape: "cookie6"
        color: root.card ? root.card.tone(root.imageFailed ? Colours.m3errorContainer : Colours.m3primaryContainer) : "transparent"
        MIcon {
          anchors.centerIn: parent
          text: root.imageFailed ? "broken_image" : "add_photo_alternate"
          size: root.card ? root.card.pt(Tk.iconSize.medium) : 12
          color: root.imageFailed ? Colours.m3onErrorContainer : Colours.m3onPrimaryContainer
        }
      }
      MText {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        horizontalAlignment: Text.AlignHCenter
        text: root.imageFailed ? "Image missing" : "Add image"
        font.pointSize: root.card ? root.card.pt(Tk.label.medium) : 10
        weight: Font.DemiBold
        elide: Text.ElideRight
      }
    }
  }

  // Loaded image masked to outer shape or rounded card
  Item {
    anchors.fill: parent
    visible: !!root.card && !root.needsFile
    layer.enabled: !GameMode.enabled
    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Colours.m3shadow; shadowOpacity: 0.25; shadowBlur: 0.45; shadowVerticalOffset: 4 }

    MShape {
      id: shapeMask
      anchors.fill: parent
      visible: false
      layer.enabled: true
      shape: root.shaped && root.card ? root.card.shape : "circle"
      color: Colours.m3onSurface
    }
    Rectangle {
      id: roundMask
      anchors.fill: parent
      visible: false
      layer.enabled: true
      radius: root.boxRadius
      color: Colours.m3onSurface
    }
    Item {
      anchors.fill: parent
      layer.enabled: true
      layer.smooth: true
      layer.effect: ShaderMaskEffect { maskItem: root.shaped ? shapeMask : roundMask }

      Image {
        id: mainImg
        anchors.fill: parent
        visible: !root.isGif
        source: !root.isGif ? root.sourceUrl : ""
        sourceSize: Qt.size(root.decodeCap, root.decodeCap)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        mipmap: true
      }
      AnimatedImage {
        id: gifImg
        anchors.fill: parent
        visible: root.isGif
        source: root.isGif ? root.sourceUrl : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        playing: visible && root.live && !GameMode.enabled
      }
    }
    MShape {
      visible: root.shaped
      anchors.fill: parent
      shape: root.shaped && root.card ? root.card.shape : "circle"
      color: "transparent"
      strokeColor: root.rim
      strokeWidth: 1.5
    }
    Rectangle {
      visible: !root.shaped
      anchors.fill: parent
      color: "transparent"
      radius: root.boxRadius
      border.width: 1
      border.color: root.rim
    }
  }
}
