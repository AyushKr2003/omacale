import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."

// The fork's NoteDetailView.qml: the open note, drawn from its Markdown or
// as text to edit. A new note starts in the editor.
ColumnLayout {
  id: root
  readonly property string noteId: NotesStore.noteId
  readonly property var note: NotesStore.note
  readonly property string colour: note && note.color ? note.color : "none"
  readonly property bool tinted: colour !== "none"
  readonly property color accent: NotesStore.accent(colour)
  readonly property bool blank: title.text.trim() === "" && body.text.trim() === ""
  property bool editing: false
  property bool sure: false
  property bool copied: false
  property string loaded: ""       // the note the fields belong to
  property string prompt: ""
  readonly property var prompts: ["Capture a fleeting thought…", "Write something worth remembering…", "What's on your mind today?",
    "Ideas are fragile — write them down…", "Start writing… (Markdown supported)", "Got a sudden spark of inspiration?", "Turn chaos into clarity…",
    "Clear your mind, one line at a time…", "A note to your future self…", "What did you learn today?", "Capture the details while they are fresh…"]

  spacing: Tk.spacing.medium

  onNoteIdChanged: load()
  Component.onCompleted: load()
  function load() {
    commit()
    loaded = ""
    const n = NotesStore.findNote(noteId)
    if (!n) return                   // the fields stay for the fade out
    sure = false
    title.text = n.title || ""
    body.text = n.body || ""
    view.contentY = 0
    editing = blank
    prompt = prompts[Math.floor(Math.random() * prompts.length)]
    loaded = noteId
    if (editing) Qt.callLater(takeFocus)
  }
  function commit() {
    typing.stop()
    if (loaded !== "") NotesStore.updateNote(loaded, { title: title.text, body: body.text })
  }
  function takeFocus() {
    if (!editing) return false
    body.forceActiveFocus()
    return true
  }
  function edit(at) {
    editing = true
    body.forceActiveFocus()
    body.cursorPosition = Math.max(0, Math.min(body.length, at))
    Qt.callLater(() => body.follow(view))
  }
  function back() {
    commit()
    if (editing && !blank) { editing = false; return }
    close()
  }
  function close() { commit(); loaded = ""; NotesStore.closeNote() }
  onEditingChanged: if (!editing) { title.focus = false; body.focus = false }

  Timer { id: typing; interval: 800; onTriggered: root.commit() }
  Timer { id: sureTimer; interval: 3000; onTriggered: root.sure = false }
  Timer { id: copiedTimer; interval: 1500; onTriggered: root.copied = false }

  RowLayout {
    Layout.fillWidth: true
    spacing: Tk.spacing.medium
    IconButton { Layout.alignment: Qt.AlignTop; type: "tonal"; icon: "arrow_back"; onClicked: root.close() }
    Item {
      Layout.fillWidth: true
      Layout.alignment: Qt.AlignTop
      implicitHeight: Tk.px(36)
      MTextField {
        id: title
        anchors.fill: parent
        clip: true
        font.pointSize: Tk.title.medium
        weight: Font.Medium
        onTextChanged: if (root.loaded !== "") typing.restart()
        onAccepted: root.edit(body.length)
        Keys.onEscapePressed: root.back()
      }
      MText { visible: title.text === "" && title.preeditText === ""; anchors.verticalCenter: parent.verticalCenter; text: "Title"; font.pointSize: Tk.title.medium; color: Colours.m3onSurfaceVariant }
    }
    ColumnLayout {
      Layout.alignment: Qt.AlignTop
      spacing: Tk.px(6)
      RowLayout {
        Layout.alignment: Qt.AlignRight
        spacing: Tk.spacing.extraSmall
        IconButton {
          type: "tonal"
          icon: root.editing ? "visibility" : "edit"
          onClicked: if (root.editing) { root.commit(); root.editing = false } else root.edit(body.length)
        }
        IconButton {
          type: root.copied ? "filled" : "tonal"
          icon: root.copied ? "check" : "content_copy"
          disabled: root.blank
          onClicked: {
            Quickshell.clipboardText = [title.text.trim(), body.text.trim()].filter(s => s).join("\n\n")
            root.copied = true
            copiedTimer.restart()
            Toaster.toast("Copied to clipboard", title.text.trim() || "Note", "content_copy")
          }
        }
        IconButton {
          type: root.note && root.note.pinned ? "filled" : "tonal"
          icon: "push_pin"
          onClicked: { root.commit(); NotesStore.updateNote(root.noteId, { pinned: !root.note.pinned }) }
        }
        IconButton {
          type: "tonal"
          icon: root.sure ? "check" : "delete"
          inactiveColour: root.sure ? Colours.m3error : Colours.m3secondaryContainer
          inactiveOnColour: root.sure ? Colours.m3onError : Colours.m3onSecondaryContainer
          onClicked: {
            if (!root.sure) { root.sure = true; sureTimer.restart(); return }
            const id = root.loaded
            typing.stop()
            root.loaded = ""
            NotesStore.deleteNote(id)
          }
        }
      }
      Row {
        Layout.alignment: Qt.AlignRight
        spacing: Tk.px(6)
        Repeater {
          model: ["none", "primary", "secondary", "tertiary", "pink"]
          Item {
            id: dot
            required property string modelData
            readonly property bool chosen: root.colour === modelData
            width: Tk.px(18)
            height: Tk.px(18)
            MShape {
              anchors.centerIn: parent
              implicitSize: Tk.px(16)
              shape: dot.chosen ? "gem" : "circle"
              color: dot.modelData === "none" ? Colours.m3surfaceContainerHighest : NotesStore.accent(dot.modelData)
              strokeColor: dot.chosen ? Colours.m3onSurface : Qt.alpha(Colours.m3outlineVariant, 0.4)
              strokeWidth: dot.chosen ? 1.5 : 1
              scale: dotState.containsMouse ? 1.18 : 1
              Behavior on scale { Anim {} }
              MIcon { visible: dot.modelData === "none"; anchors.centerIn: parent; text: "close"; size: Tk.font(9); color: Colours.m3onSurfaceVariant }
            }
            StateLayer { id: dotState; radius: height / 2; onClicked: { root.commit(); NotesStore.updateNote(root.noteId, { color: dot.modelData }) } }
          }
        }
      }
    }
  }

  Rectangle {
    Layout.fillWidth: true
    Layout.fillHeight: true
    radius: Tk.rounding.large
    color: root.tinted ? Qt.tint(Colours.m3surfaceContainerHigh, Qt.alpha(root.accent, 0.22)) : Colours.m3surfaceContainerHigh
    border.width: 1
    border.color: Qt.alpha(root.tinted ? root.accent : Colours.m3outlineVariant, root.tinted ? 0.45 : 0.35)
    Behavior on color { CAnim {} }
    Behavior on border.color { CAnim {} }

    Loader {
      anchors.fill: parent
      anchors.margins: Tk.padding.large
      active: root.visible && !root.editing
      sourceComponent: MarkdownView {
        source: body.text
        accent: root.accent
        tinted: root.tinted
        onEditAt: at => root.edit(at)
      }
    }
    FadeFlickable {
      id: view
      anchors.fill: parent
      anchors.margins: Tk.padding.large
      visible: root.editing
      fadeAmount: 0.08
      clip: true
      contentHeight: body.height
      MTextArea {
        id: body
        width: view.width
        height: Math.max(implicitHeight, view.height)
        placeholder: root.prompt
        onCursorRectangleChanged: if (root.editing) follow(view)
        onTextChanged: if (root.loaded !== "") typing.restart()
        Keys.onEscapePressed: root.back()
      }
    }
  }
}
