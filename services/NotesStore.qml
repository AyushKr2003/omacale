pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core/NotesModel.js" as M
import ".."

// The fork's services/NotesStore.qml: notes and to-dos in
// $XDG_STATE_HOME/omacale/notes.json, in the fork's format, so its file can be
// dropped in. The rules are core/NotesModel.js.
//
// The fork writes a fresh file over one it can't read; here that one is left
// alone and the tab says so. Habits roll over when the tab is opened
// (refresh), not on a timer that never stops.
QtObject {
  id: root

  readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omacale"
  property bool ready: false
  property bool broken: false
  property var rest: ({})

  property var notes: []
  property var todos: []
  property var trashTodos: []
  property string viewMode: "grid"          // grid | list
  property string todoSortMode: "latest"    // latest | date
  // "Now" as the tab last asked for it; due dates are worked out from it.
  property date now: new Date()

  // The note and to-do open in the tab.
  property string noteId: ""
  property string todoId: ""
  readonly property var note: findNote(noteId)
  readonly property var todo: findTodo(todoId)
  // In a handler of the ids, use these: `note` and `todo` may not have caught
  // up yet, and an editor filled from the old one would save it over the new.
  function findNote(id) { return notes.find(n => n.id === id) || null }
  function findTodo(id) { return todos.find(t => t.id === id) || trashTodos.find(t => t.id === id) || null }

  readonly property var pinned: notes.filter(n => n.pinned)
  readonly property var others: notes.filter(n => !n.pinned)
  readonly property var active: M.sorted(todos, todoSortMode, now)
  readonly property var habitsDone: todos.filter(t => t.done && t.repeating).concat(trashTodos.filter(t => t.repeating))
  readonly property var binned: todos.filter(t => t.done && !t.repeating).concat(trashTodos.filter(t => !t.repeating))
  readonly property string resetsIn: M.resetsIn(now)

  function due(text) { return M.due(text, now) }
  function isDone(t) { return !!t && (!!t.done || trashTodos.some(x => x.id === t.id)) }
  function refresh() {
    now = new Date()
    const next = M.rolled(todos, now)
    if (next !== todos) { todos = next; save() }
  }
  // A note's accent, by the fork's names.
  function accent(name) {
    return name === "secondary" ? Colours.m3secondary : name === "tertiary" ? Colours.m3tertiary : name === "pink" ? Colours.m3error
      : name === "surface" ? Colours.m3outline : Colours.m3primary
  }

  // --------------------------------------------------------------- notes
  function newNote() {
    if (!ready) return
    const t = Date.now()
    const n = { id: "note_" + t + "_" + Math.floor(Math.random() * 1000), title: "", body: "", pinned: false, color: "none", type: "note", createdAt: t, updatedAt: t }
    notes = [n].concat(notes)
    noteId = n.id
  }
  function updateNote(id, changes) {
    const n = notes.find(x => x.id === id)
    if (!n || Object.keys(changes).every(k => n[k] === changes[k])) return
    notes = notes.map(x => x.id === id ? M.copy(x, Object.assign({ updatedAt: Date.now() }, changes)) : x)
    save()
  }
  function deleteNote(id) {
    if (noteId === id) noteId = ""
    notes = notes.filter(n => n.id !== id)
    save()
  }
  // A note with nothing in it isn't kept.
  function closeNote() {
    const n = note
    noteId = ""
    if (n && M.blank(n)) deleteNote(n.id)
  }

  // -------------------------------------------------------------- to-dos
  function addTodo(title, dueDate, repeating) {
    const clean = String(title || "").trim().slice(0, 300)
    if (!ready || clean === "") return
    const t = Date.now()
    todos = [{ id: "todo_" + t + "_" + Math.floor(Math.random() * 1000), title: clean, done: false, due: dueDate || "", repeating: !!repeating,
      streak: 0, lastCompletedDate: "", type: "task", createdAt: t, shapeIndex: Math.floor(Math.random() * 1000) }].concat(todos)
    save()
  }
  function updateTodo(id, changes) {
    const t = todos.concat(trashTodos).find(x => x.id === id)
    if (!t || Object.keys(changes).every(k => t[k] === changes[k])) return
    const edit = x => x.id === id ? M.copy(x, changes) : x
    todos = todos.map(edit)
    trashTodos = trashTodos.map(edit)
    save()
  }
  function completeTodo(id) {
    now = new Date()
    todos = todos.map(t => t.id === id ? M.completed(t, now) : t)
    save()
  }
  function binTodo(id) {
    const t = todos.find(x => x.id === id)
    if (!t) return
    trashTodos = [M.copy(t, { done: true, deletedAt: Date.now() })].concat(trashTodos)
    todos = todos.filter(x => x.id !== id)
    save()
  }
  function restoreTodo(id) {
    const t = trashTodos.find(x => x.id === id)
    if (t) {
      const back = M.copy(t, { done: false })
      delete back.deletedAt
      trashTodos = trashTodos.filter(x => x.id !== id)
      todos = [back].concat(todos)
    } else todos = todos.map(x => x.id === id ? M.copy(x, { done: false }) : x)
    save()
  }
  function deleteTodo(id) {
    if (todoId === id) todoId = ""
    trashTodos = trashTodos.filter(t => t.id !== id)
    todos = todos.filter(t => t.id !== id)
    save()
  }
  // Habits stay.
  function emptyBin() {
    trashTodos = trashTodos.filter(t => t.repeating)
    todos = todos.filter(t => !t.done || t.repeating)
    save()
  }
  // For a row that goes away while it is being struck out: once the lists
  // have finished changing.
  function finishLater(id, bin) { Qt.callLater(bin ? binTodo : completeTodo, id) }

  function setViewMode(m) { viewMode = m; save() }
  function setSort(m) { todoSortMode = m; save() }

  // ---------------------------------------------------------------- file
  function save() { if (ready) saver.restart() }
  function flush() {
    if (!ready || !saver.running) return
    saver.stop()
    file.setText(JSON.stringify(Object.assign({}, rest, { notes: notes.filter(n => !M.blank(n)), todos: todos, trashTodos: trashTodos,
      settings: Object.assign({}, rest.settings, { viewMode: viewMode, todoSortMode: todoSortMode }) }), null, 2))
  }
  property Timer saver: Timer {
    interval: 400
    onTriggered: { running = true; root.flush() }
  }
  Component.onDestruction: flush()

  property Process mkdir: Process {
    running: true
    command: ["mkdir", "-p", root.dir]
    onExited: root.file.path = root.dir + "/notes.json"
  }
  // The file as it was when the shell started.
  property FileView backup: FileView { atomicWrites: true; printErrors: false }
  property FileView file: FileView {
    atomicWrites: true
    printErrors: false
    onLoaded: {
      if (root.ready || root.broken) return
      const raw = text(), d = M.load(raw)
      if (!d) {
        root.broken = true
        console.warn("Omacale: notes.json is unreadable, leaving it alone")
        return
      }
      root.rest = d.rest
      root.notes = d.notes
      root.todos = d.todos
      root.trashTodos = d.trashTodos
      root.viewMode = d.viewMode
      root.todoSortMode = d.todoSortMode
      root.ready = true
      if (raw.trim() !== "") {
        root.backup.path = root.dir + "/notes.json.bak"
        root.backup.setText(raw)
      }
      root.refresh()
    }
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) root.ready = true; else if (path !== "") root.broken = true }
  }
}
