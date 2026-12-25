import QtQuick
import QtQuick.Layouts
import "../../.."

// Label with an optional muted subtext, used by every settings row. With a
// `resetKey`, the arrow that puts that setting back follows the label.
ColumnLayout {
  id: root
  property string text
  property string subtext
  property real textSize: Tk.body.small
  property string resetKey: ""
  property bool wrong: false
  signal restored()
  spacing: 0
  Item {
    Layout.fillWidth: true
    implicitWidth: label.implicitWidth + (reset.visible ? reset.width + Tk.spacing.small : 0)
    // As tall as the label alone: the arrow doesn't make its row taller.
    implicitHeight: label.implicitHeight
    MText {
      id: label
      width: Math.min(implicitWidth, parent.width - (reset.visible ? reset.width + Tk.spacing.small : 0))
      text: root.text
      font.pointSize: root.textSize
      elide: Text.ElideRight
    }
    ResetButton {
      id: reset
      x: label.width + Tk.spacing.small
      anchors.verticalCenter: label.verticalCenter
      key: root.resetKey
      onRestored: root.restored()
    }
  }
  MText {
    Layout.fillWidth: true
    visible: text !== ""
    text: root.subtext
    color: root.wrong ? Colours.m3error : Colours.m3outline
    font.pointSize: Tk.label.small
    elide: Text.ElideRight
  }
}
