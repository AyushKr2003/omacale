import QtQuick
import QtQuick.Effects
import "../../.."
import "../../../core/WidgetGrid.js" as G

// The fork's widgets/CustomTextWidget.qml. Text is always PlainText; edited in
// WidgetEditor while arranging. No backdrop shows a soft halo/shadow so text
// stays readable over light or dark wallpapers.
Item {
  id: root
  property var card

  readonly property var opts: card && card.entry && card.entry.options ? card.entry.options : ({})
  readonly property string rawText: String(opts.content !== undefined ? opts.content : (opts.text || ""))
  readonly property bool isEmpty: rawText.trim() === ""
  readonly property string displayText: isEmpty ? "Note to self" : rawText
  readonly property int baseFontSize: G.clamp(Math.round(Number(opts.fontSize) || 28), 12, 140)
  readonly property real fontPt: card ? card.pt(Tk.font(baseFontSize)) : baseFontSize
  readonly property string colorRole: String(opts.colorRole || "onSurface")
  readonly property string alignMode: String(opts.align || opts.alignment || "center").toLowerCase()
  readonly property string backdropMode: ["none", "pill", "card", "shape"].includes(opts.backdropMode) ? opts.backdropMode : "none"
  readonly property bool hasBackdrop: backdropMode !== "none" || (!!card && !card.locked)
  readonly property bool isShape: backdropMode === "shape"
  readonly property real rawMaxW: G.clampSize("customText", opts.maxWidth)
  readonly property real effMaxW: card && card.liveSize > 0 ? card.liveSize : rawMaxW
  readonly property real unit: card ? Math.max(0.01, card.px(1000) / 1000) : 1
  readonly property int padH: card ? card.px(isShape ? 28 : backdropMode === "pill" ? 22 : backdropMode === "card" ? 18 : 12) : 12
  readonly property int padV: card ? card.px(isShape ? 28 : backdropMode === "none" ? 8 : 14) : 8

  readonly property color ink: {
    if (isEmpty && backdropMode === "none") return Qt.alpha(Colours.m3onSurfaceVariant, 0.78)
    if (colorRole === "primary") return Colours.m3primary
    if (colorRole === "secondary") return Colours.m3secondary
    if (colorRole === "tertiary") return Colours.m3tertiary
    if (colorRole === "onSurfaceVariant") return Colours.m3onSurfaceVariant
    if (colorRole === "white") return Qt.rgba(1, 1, 1, 1)
    return Colours.m3onSurface
  }
  readonly property bool lightInk: (0.299 * ink.r + 0.587 * ink.g + 0.114 * ink.b) > 0.5
  readonly property int hAlign: alignMode === "left" || alignMode === "start" ? Text.AlignLeft
    : alignMode === "right" || alignMode === "end" ? Text.AlignRight : Text.AlignHCenter

  readonly property color plate: {
    if (!card) return Colours.palette.m3surfaceContainer
    if (card.material) return Colours.palette.m3surfaceContainer
    const o = card.cfg.opacity
    return Qt.alpha(Colours.palette.m3surface, card.style === "blur" ? G.clamp(o * 0.85, 0.32, 0.85) : G.clamp(o * 0.68, 0.32, 0.72))
  }
  readonly property color rim: !card ? Colours.m3outlineVariant
    : Qt.alpha(card.material ? Colours.m3outlineVariant : Qt.tint(Colours.m3outlineVariant, Qt.alpha(Colours.m3onSurface, 0.24)), 0.55)

  readonly property real maxLinePx: Math.max(card ? card.px(100) : 100, effMaxW * unit - padH * 2)
  readonly property real singleW: Math.min(maxLinePx, Math.ceil(metrics.advanceWidth) + 8)
  readonly property real minBox: card ? card.px(isShape ? 140 : 100) : 100
  readonly property real shapeBox: Math.max(minBox, singleW + padH * 2, Math.ceil(wrapMeasure.implicitHeight) + padV * 2)
  readonly property real designW: Math.round((isShape ? shapeBox : Math.max(minBox, singleW + padH * 2)) / unit)
  readonly property real designH: Math.round((isShape ? shapeBox : Math.max(card ? card.px(48) : 48, Math.ceil(wrapMeasure.implicitHeight) + padV * 2)) / unit)

  onDesignWChanged: syncDims()
  onDesignHChanged: syncDims()
  onCardChanged: syncDims()
  function syncDims() {
    if (!root.card) return
    const prev = root.card.measured
    if (prev && Math.abs((prev.w || 0) - root.designW) < 1 && Math.abs((prev.h || 0) - root.designH) < 1) return
    root.card.reportMeasured({ w: root.designW, h: root.designH })
  }

  TextMetrics {
    id: metrics
    font.family: Tk.clock
    font.pointSize: root.fontPt
    font.weight: Font.Bold
    text: root.displayText
  }
  MText {
    id: wrapMeasure
    visible: false
    width: Math.max(40, root.singleW)
    text: root.displayText
    textFormat: Text.PlainText
    font.family: Tk.clock
    font.pointSize: root.fontPt
    axes: ({})
    weight: Font.Bold
    wrapMode: Text.WordWrap
  }

  // Backdrop plate (when configured, or faintly while arranging so the card is easy to grab)
  Item {
    anchors.fill: parent
    visible: !!root.card && root.hasBackdrop
    Rectangle {
      visible: !root.isShape
      anchors.fill: parent
      radius: root.backdropMode === "pill" ? Math.min(height / 2, root.card ? root.card.px(32) : 32)
        : root.card ? Tk.rounding.extraLarge * G.clamp(root.card.s, 0.8, 1.25) : 0
      color: root.backdropMode === "none" ? Qt.alpha(Colours.palette.m3surface, 0.28) : root.plate
      border.width: 1
      border.color: root.rim
    }
    MShape {
      visible: root.isShape
      anchors.fill: parent
      shape: root.isShape && root.card ? root.card.shape : "circle"
      color: root.plate
      strokeColor: root.rim
      strokeWidth: 1
    }
  }

  MText {
    anchors.centerIn: parent
    width: Math.max(40, root.width - root.padH * 2)
    text: root.displayText
    textFormat: Text.PlainText
    font.family: Tk.clock
    font.pointSize: root.fontPt
    axes: ({})
    weight: Font.Bold
    color: root.ink
    horizontalAlignment: root.hAlign
    wrapMode: Text.WordWrap
    elide: Text.ElideRight

    layer.enabled: !root.hasBackdrop && !GameMode.enabled
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowBlur: 0.45
      shadowOpacity: root.lightInk ? 0.62 : 0.72
      shadowVerticalOffset: root.lightInk ? 2 : 0
      shadowColor: root.lightInk ? Colours.m3shadow : Qt.rgba(1, 1, 1, 1)
    }
  }
}
