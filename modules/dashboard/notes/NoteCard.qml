import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../core/NotesModel.js" as M

// A note in the grid or list (the fork's NoteCardItem.qml), or, with `more`,
// the top of a stack standing for that many others (NoteStackCard.qml).
Item {
  id: root
  property var note
  property bool list: false
  property int more: 0
  signal clicked()

  readonly property bool stacked: more > 0
  readonly property bool tinted: !!note.color && note.color !== "none"
  readonly property color accent: NotesStore.accent(note.color)
  readonly property bool hovered: hover.hovered
  property bool copied: false

  function tint(base, amount) { return tinted ? Qt.tint(base, Qt.alpha(accent, amount)) : base }

  implicitHeight: Tk.px(list ? 70 : 118)
  HoverHandler { id: hover }
  Timer { id: copiedTimer; interval: 1200; onTriggered: root.copied = false }

  // The cards behind, fanning out under the pointer.
  component Behind: Rectangle {
    property real spread
    property real k: spread * (root.hovered ? 1.5 : 1) * (root.list ? 0.6 : 1)
    visible: root.stacked
    x: card.x + 4 * k
    y: card.y - 3 * k
    width: card.width
    height: card.height
    rotation: 1.8 * k
    transformOrigin: Item.BottomLeft
    radius: card.radius
    color: root.tint(Colours.m3surfaceContainerHighest, 0.16)
    border.width: 1
    border.color: Qt.alpha(root.tinted ? root.accent : Colours.m3outlineVariant, 0.45)
    antialiasing: true
    Behavior on k { Anim {} }
  }
  Behind { spread: 2; visible: root.more > 1 }
  Behind { spread: 1 }

  Rectangle {
    id: card
    x: root.stacked ? Tk.px(4) : 0
    y: root.stacked ? Tk.px(root.list ? 9 : 16) : 0
    width: root.width - (root.stacked ? Tk.px(root.list ? 22 : 28) : 0)
    height: root.height - (root.stacked ? Tk.px(root.list ? 13 : 20) : 0)
    radius: Tk.rounding.medium
    color: root.tint(root.hovered ? Colours.m3surfaceContainerHighest : Colours.m3surfaceContainerHigh, 0.22)
    border.width: 1
    border.color: root.hovered ? root.accent : Qt.alpha(root.tinted ? root.accent : Colours.m3outlineVariant, 0.45)
    clip: true
    Behavior on color { CAnim {} }
    Behavior on border.color { CAnim {} }

    StateLayer { color: root.accent; onClicked: root.clicked() }

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: Tk.padding.medium
      spacing: Tk.px(4)
      RowLayout {
        Layout.fillWidth: true
        Layout.rightMargin: copy.shown ? copy.width : 0
        spacing: Tk.spacing.small
        Behavior on Layout.rightMargin { Anim {} }
        MText {
          Layout.fillWidth: true
          readonly property string title: String(root.note.title || "").trim()
          text: title || "Untitled"
          color: title ? Colours.m3onSurface : Colours.m3onSurfaceVariant
          font.pointSize: Tk.body.medium
          weight: Font.DemiBold
          elide: Text.ElideRight
          maximumLineCount: 1
        }
        MIcon { visible: !!root.note.pinned; text: "push_pin"; color: root.accent }
      }
      MText {
        Layout.fillWidth: true
        Layout.fillHeight: true
        text: root.list ? M.snippet(root.note.body).replace(/\s*\n\s*/g, "  ") : M.snippet(root.note.body)
        color: Colours.m3onSurfaceVariant
        opacity: 0.85
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        maximumLineCount: root.list ? 1 : root.stacked ? 2 : 3
      }
    }

    Rectangle {
      visible: root.stacked
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.margins: Tk.padding.small
      width: moreRow.implicitWidth + Tk.padding.small * 2
      height: moreRow.implicitHeight + Tk.px(4)
      radius: height / 2
      color: Colours.palette.m3surfaceContainerHighest
      Row {
        id: moreRow
        anchors.centerIn: parent
        spacing: Tk.px(4)
        MText { anchors.verticalCenter: parent.verticalCenter; text: "View all (+" + root.more + ")"; font.pointSize: Tk.label.small; color: root.hovered ? Colours.m3primary : Colours.m3onSurfaceVariant }
        MIcon { anchors.verticalCenter: parent.verticalCenter; text: "arrow_forward"; size: Tk.label.medium; color: root.hovered ? Colours.m3primary : Colours.m3onSurfaceVariant }
      }
    }

    IconButton {
      id: copy
      readonly property bool shown: String(root.note.body || "").trim() !== "" && (root.hovered || root.copied)
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.margins: Tk.padding.small
      width: Tk.px(26)
      height: Tk.px(26)
      type: "tonal"
      iconSize: Tk.label.large
      icon: root.copied ? "check" : "content_copy"
      visible: opacity > 0.01
      opacity: shown ? 1 : 0
      onClicked: {
        Quickshell.clipboardText = root.note.body
        root.copied = true
        copiedTimer.restart()
        Toaster.toast("Copied to clipboard", String(root.note.title || "").trim() || "Note", "content_copy")
      }
      Behavior on opacity { Anim { type: "fastEffects" } }
    }
  }
}
