import QtQuick
import "../.."

// MTextField's look over several lines (the fork uses a bare Controls
// TextArea): wrapped text with a placeholder. In a Flickable, call follow().
TextEdit {
  id: root
  property string placeholder: ""
  property int opsz: Tk.body.medium

  color: Colours.m3onSurface
  selectionColor: Qt.alpha(Colours.m3primary, 0.4)
  selectedTextColor: color
  selectByMouse: true
  wrapMode: TextEdit.Wrap
  textFormat: TextEdit.PlainText
  font.family: Tk.sans
  font.pointSize: opsz
  font.variableAxes: ({ "ROND": 25, "wght": Font.Normal, "opsz": opsz })
  renderType: Text.NativeRendering
  cursorDelegate: Rectangle {
    id: cursor
    width: 1.5
    radius: 1
    color: Colours.m3primary
    visible: root.cursorVisible
    SequentialAnimation on opacity {
      running: root.activeFocus && cursor.visible
      loops: Animation.Infinite
      PropertyAction { value: 1 }
      PauseAnimation { duration: 500 }
      PropertyAction { value: 0 }
      PauseAnimation { duration: 500 }
    }
  }
  Behavior on color { CAnim {} }

  // Keeps the cursor on show in the Flickable it is in.
  function follow(view) {
    const top = cursorRectangle.y, bottom = top + cursorRectangle.height
    if (top < view.contentY) view.contentY = Math.max(0, top - Tk.padding.small)
    else if (bottom > view.contentY + view.height) view.contentY = bottom - view.height + Tk.padding.small
  }

  MText {
    visible: root.length === 0 && !root.inputMethodComposing
    width: parent.width
    text: root.placeholder
    color: Colours.m3onSurfaceVariant
    font.pointSize: root.opsz
    wrapMode: Text.Wrap
  }
}
