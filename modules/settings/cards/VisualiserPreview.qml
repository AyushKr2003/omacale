import QtQuick
import Quickshell.Widgets
import "../../.."
import "../../../core/VisualiserModel.js" as VM

// The preview at the top of the fork's nexus/pages/background/VisualiserPage:
// the visualiser itself in a low band, moving with the music, or by itself.
Item {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  readonly property var zeros: VM.zeros(Sys.visBars)
  implicitHeight: Tk.px(150) + Tk.spacing.small
  Component.onCompleted: Sys.visualiserWanted += 1
  Component.onDestruction: Sys.visualiserWanted -= 1

  ClippingRectangle {
    anchors.left: parent.left
    anchors.right: parent.right
    height: Tk.px(150)
    radius: Tk.rounding.extraLarge
    color: Colours.m3surfaceContainerLowest
    border.width: 1
    border.color: Qt.alpha(Colours.m3outlineVariant, 0.35)

    VisualiserView {
      id: view
      anchors.fill: parent
      anchors.margins: style === "glow" ? 0 : Tk.padding.small
      preview: true
      running: root.visible
      values: Sys.visValues.length ? Sys.visValues : root.zeros
    }
    Rectangle {
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.margins: Tk.padding.small
      width: name.implicitWidth + Tk.padding.medium * 2
      height: name.implicitHeight + Tk.padding.extraSmall * 2
      radius: height / 2
      color: Qt.alpha(Colours.palette.m3surfaceContainerHigh, 0.8)
      MText {
        id: name
        anchors.centerIn: parent
        text: ({ aurora: "Aurora", bars: "Bars", wave: "Wave", dots: "Dots", glow: "Ambient Edge Glow" })[view.style]
        color: Colours.m3onSurfaceVariant
        font.pointSize: Tk.label.small
      }
    }
  }
}
