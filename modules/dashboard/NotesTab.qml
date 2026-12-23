import QtQuick
import "../.."

// The fork's dashboard "Notes" tab (modules/dashboard/NotesTab.qml): to-dos
// beside notes. Picking a date widens the to-dos; an open note takes it all.
Item {
  id: root
  property bool active: false
  // Something is open that is typed into. ScreenScope then keeps the drawer
  // out and gives it the keyboard, however it was opened.
  readonly property bool typing: active && (todos.adding || todos.open || notes.open)
  // It is a field that has the keyboard: not while a note is only read.
  readonly property bool inField: typing && (!notes.open || notes.editing)
  readonly property bool wide: notes.open

  implicitWidth: Tk.px(840)
  implicitHeight: Tk.px(480)

  // Leaving puts everything away, so that the tab never opens holding the
  // keyboard for a note left open.
  onActiveChanged: {
    if (active) { NotesStore.refresh(); return }
    todos.commit()
    notes.commit()
    todos.stopAdding()
    NotesStore.todoId = ""
    NotesStore.closeNote()
    NotesStore.flush()
  }
  Timer { interval: 60000; repeat: true; running: root.active; onTriggered: NotesStore.refresh() }

  // False when nothing here is being typed in.
  function takeFocus() {
    if (notes.open) return notes.takeFocus()
    if (!todos.open && !todos.adding) return false
    todos.takeFocus()
    return true
  }
  // Escape: one step back.
  function back() { if (notes.open) notes.back(); else todos.back() }
  onTypingChanged: if (typing) Qt.callLater(takeFocus)

  readonly property real gap: wide ? 0 : Tk.spacing.medium
  property real share: wide ? 0 : todos.picking ? 0.58 : 0.4
  Behavior on share { Anim { type: "emphasized" } }

  TodoPanel {
    id: todos
    width: Math.max(0, (root.width - root.gap) * root.share)
    height: root.height
    enabled: !root.wide
    visible: opacity > 0.01
    opacity: Math.min(1, root.share / 0.4)
    clip: true
  }
  NotesPanel {
    id: notes
    x: todos.width + root.gap * Math.min(1, root.share / 0.4)
    width: root.width - x
    height: root.height
    clip: true
  }
}
