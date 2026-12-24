import QtQuick
import QtQuick.Controls
import Quickshell.Widgets
import "../.."
import "../../core/LauncherSearch.js" as LS

// The clipboard preview panel: its own drawer beside the launcher while it
// shows ">clipboard " rows, as Caelestia PR #1298's ClipboardPreview (its
// background is ScreenScope's r8; this draws only the content). Unlike the
// PR it shows every entry, not only images: the whole text of the selected
// entry as Omarchy's clipboard panel does, or its image. `row` is a
// ClipboardHistory.js displayRows() row.
//
// From the fork's ClipboardPreview: a small pill with what the entry is (its
// size, lines and colour for a text, its pixels and format for an image), and
// text that looks like code in the monospace face, the rest in the body face.
Item {
  id: root

  property var row: null

  readonly property bool isImage: !!row && row.previewImage !== ""
  readonly property bool isCode: !!row && !isImage && LS.looksLikeCode(row.fullText)
  readonly property string swatch: !!row && !isImage ? LS.colourOf(row.fullText) : ""
  // The pill under a text takes room of its own, so the text isn't cut by it.
  readonly property real metaH: !!row && !isImage ? metaPill.height + Tk.spacing.small : 0
  readonly property string meta: {
    if (!row) return ""
    if (!isImage) return LS.textMeta(row.fullText, 8192)
    const w = image.sourceSize.width, h = image.sourceSize.height
    const kind = String(row.mime || "").split("/").pop().toUpperCase()
    return (w > 0 ? w + " × " + h + " · " : "") + kind
  }

  // The panel is sized to what it shows; ScreenScope reads `fit`, the
  // content size. An image takes its own aspect ratio, as the PR's
  // targetHeight does (there the height only, 200-600px): fitted inside
  // maxW x maxH, and small ones raised to minSide on their longer side;
  // while the next image loads the last fit stays, so the panel doesn't
  // jump. Text is textW wide and only as tall as it needs, up to maxH, past
  // which it is cut off (and scrolls).
  property real maxW: 0
  property real maxH: 0
  property real textW: 0
  // The panel's bottom inset is trimmed by the frame border (as every
  // drawer's frame side is); text gets it back so it sits as far from the
  // bottom as from the top.
  readonly property real textBottom: Tk.padding.medium + Tk.padding.large - Math.max(0, Tk.padding.large - Tk.frameBorder)
  readonly property real minSide: Tk.px(240)
  readonly property bool imageReady: isImage && image.status === Image.Ready && image.sourceSize.width > 0
  property size fit: Qt.size(0, 0)
  function refit() {
    if (!row) return
    if (!isImage) {
      if (textW > 0 && maxH > 0) fit = Qt.size(textW, Math.min(maxH, Math.ceil(body.implicitHeight) + Tk.padding.medium + textBottom + metaH))
      return
    }
    if (!imageReady || maxW <= 0 || maxH <= 0) return
    const iw = image.sourceSize.width, ih = image.sourceSize.height
    const s = Math.min(maxW / iw, maxH / ih, Math.max(1, minSide / Math.max(iw, ih)))
    fit = Qt.size(Math.round(iw * s), Math.round(ih * s))
  }
  onImageReadyChanged: refit()
  onIsImageChanged: refit()
  onMaxWChanged: refit()
  onMaxHChanged: refit()
  onTextWChanged: refit()
  onMetaHChanged: refit()

  onRowChanged: { text.contentY = 0; refit() }

  // Just the entry: its whole text, or its image, straight on the panel's
  // own surface. Its kind and the keys are left out; the rows say the first.
  Item {
    anchors.fill: parent
    visible: !!root.row
    clip: true

    ClippingRectangle {
      visible: root.isImage
      anchors.fill: parent
      radius: Tk.rounding.medium
      color: "transparent"

      Image {
        id: image
        anchors.fill: parent
        source: root.isImage ? "file://" + root.row.previewImage : ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
      }
    }

    FadeFlickable {
      id: text
      visible: !root.isImage
      anchors.fill: parent
      anchors.margins: Tk.padding.medium
      anchors.bottomMargin: root.textBottom + root.metaH
      fadeSize: Tk.px(20)
      contentWidth: width
      contentHeight: body.implicitHeight
      clip: true
      ScrollBar.vertical: MScrollBar { flickable: text }

      MText {
        id: body
        onImplicitHeightChanged: root.refit()
        width: text.width
        text: root.row && !root.isImage ? root.row.fullText : ""
        textFormat: Text.PlainText
        wrapMode: Text.WrapAnywhere
        font.family: root.isCode ? Tk.mono : Tk.sans
        font.pointSize: Tk.body.small
        color: Colours.m3onSurface
      }
    }

    // The pill: a text's under it, an image's over its corner.
    Rectangle {
      id: metaPill
      anchors.left: parent.left
      anchors.leftMargin: Tk.padding.medium
      anchors.bottom: parent.bottom
      anchors.bottomMargin: root.isImage ? Tk.padding.medium : root.textBottom
      width: Math.min(parent.width - Tk.padding.medium * 2, metaRow.implicitWidth + Tk.padding.medium * 2)
      height: metaRow.implicitHeight + Tk.padding.small
      radius: height / 2
      color: Qt.alpha(Colours.m3surfaceContainerHigh, root.isImage ? 0.85 : 1)
      visible: !!root.row

      Row {
        id: metaRow
        anchors.centerIn: parent
        spacing: Tk.spacing.small
        Rectangle {
          visible: root.swatch !== ""
          anchors.verticalCenter: parent.verticalCenter
          width: metaLabel.implicitHeight * 0.8
          height: width
          radius: width / 2
          color: root.swatch !== "" ? root.swatch : "transparent"
          border.width: 1
          border.color: Colours.m3outline
        }
        MIcon {
          anchors.verticalCenter: parent.verticalCenter
          text: root.isImage ? "image" : root.isCode ? "code" : "notes"
          size: Tk.iconSize.small
          color: Colours.m3onSurfaceVariant
        }
        MText {
          id: metaLabel
          anchors.verticalCenter: parent.verticalCenter
          text: root.meta
          font.pointSize: Tk.label.small
          color: Colours.m3onSurfaceVariant
        }
      }
    }
  }
}
