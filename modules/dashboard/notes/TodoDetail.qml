import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/NotesModel.js" as M

// The fork's TodoDetailView.qml: one to-do in full, to edit.
ColumnLayout {
  id: root
  readonly property var todo: NotesStore.todo
  readonly property string todoId: NotesStore.todoId
  readonly property bool done: NotesStore.isDone(todo)
  readonly property bool habit: !!todo && !!todo.repeating
  readonly property var due: todo ? NotesStore.due(todo.due) : null
  property bool picking: false
  property bool sure: false
  // The to-do the text belongs to.
  property string loaded: ""

  spacing: Tk.spacing.small

  onTodoIdChanged: load()
  Component.onCompleted: load()
  function load() {
    commit()
    picking = false
    sure = false
    loaded = ""
    const t = NotesStore.findTodo(todoId)
    text.text = t ? t.title || "" : ""
    text.cursorPosition = text.length
    if (t) loaded = todoId
  }
  // An emptied title keeps the old one.
  function commit() {
    typing.stop()
    if (loaded !== "" && text.text.trim() !== "") NotesStore.updateTodo(loaded, { title: text.text.trim() })
  }
  function takeFocus() { text.forceActiveFocus() }
  function back() {
    if (picking) { picking = false; return }
    commit()
    NotesStore.todoId = ""
  }
  Timer { id: typing; interval: 350; onTriggered: root.commit() }
  Timer { id: sureTimer; interval: 3000; onTriggered: root.sure = false }

  component Rule: Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Colours.m3outlineVariant; opacity: 0.4 }
  component Small: IconButton { type: "tonal"; iconSize: Tk.iconSize.small; Layout.preferredWidth: Tk.px(32); Layout.preferredHeight: Tk.px(32) }

  RowLayout {
    Layout.fillWidth: true
    spacing: Tk.spacing.small
    Small { icon: "arrow_back"; onClicked: { root.picking = false; root.back() } }
    TaskCheck {
      checked: root.done
      shape: M.taskShape(root.todo)
      onClicked: { root.commit(); if (root.done) NotesStore.restoreTodo(root.todoId); else NotesStore.completeTodo(root.todoId) }
    }
    MText {
      Layout.fillWidth: true
      text: !root.done ? "Task details" : root.habit ? NotesStore.resetsIn : "Completed"
      font.pointSize: Tk.title.small
      weight: Font.Medium
      color: root.done ? Colours.m3onSurfaceVariant : Colours.m3onSurface
      elide: Text.ElideRight
    }
    Small {
      icon: root.sure ? "check" : "delete"
      inactiveColour: root.sure ? Colours.m3error : Colours.m3secondaryContainer
      inactiveOnColour: root.sure ? Colours.m3onError : Colours.m3onSecondaryContainer
      onClicked: {
        if (!root.sure) { root.sure = true; sureTimer.restart(); return }
        const id = root.loaded
        root.loaded = ""
        NotesStore.deleteTodo(id)
      }
    }
  }
  Rule {}
  RowLayout {
    Layout.fillWidth: true
    spacing: Tk.spacing.small
    MIcon { text: root.habit ? "repeat" : "event"; color: root.habit ? Colours.m3tertiary : Colours.m3onSurfaceVariant }
    MText { text: root.habit ? "Repeats daily" : root.due ? "Due" : "No due date"; color: root.habit ? Colours.m3tertiary : Colours.m3onSurfaceVariant }
    NotePill { visible: !root.habit && root.due !== null; kind: root.due ? root.due.status : ""; text: root.due ? root.due.label : "" }
    NotePill { visible: root.habit && (root.todo.streak || 0) > 0; kind: "habit"; flame: true; text: root.todo ? String(root.todo.streak || 0) : "" }
    Item { Layout.fillWidth: true }
    Small {
      type: root.picking ? "filled" : "tonal"
      icon: root.picking ? "expand_less" : "calendar_month"
      onClicked: { if (!root.picking) NotesStore.updateTodo(root.todoId, { repeating: false }); root.picking = !root.picking }
    }
    Small {
      type: root.habit ? "filled" : "tonal"
      icon: "repeat"
      onClicked: { root.picking = false; NotesStore.updateTodo(root.todoId, root.habit ? { repeating: false } : { repeating: true, due: "" }) }
    }
    NotePill { visible: text.length >= 270; kind: text.length >= 300 ? "overdue" : ""; text: text.length + "/300" }
  }
  Rule {}

  Item {
    Layout.fillWidth: true
    Layout.fillHeight: true
    TodoDatePicker {
      anchors.fill: parent
      visible: root.picking
      value: root.todo ? root.todo.due || "" : ""
      onPicked: day => NotesStore.updateTodo(root.todoId, { due: day, repeating: false })
      onCancelled: root.picking = false
    }
    FadeFlickable {
      id: view
      anchors.fill: parent
      visible: !root.picking
      fadeAmount: 0.08
      clip: true
      contentHeight: text.height
      MTextArea {
        id: text
        width: view.width
        height: Math.max(implicitHeight, view.height)
        placeholder: "Task description…"
        color: root.done ? Colours.m3onSurfaceVariant : Colours.m3onSurface
        onCursorRectangleChanged: follow(view)
        onTextChanged: {
          if (length > 300) { const at = cursorPosition; text = text.slice(0, 300); cursorPosition = Math.min(at, 300) }
          if (root.loaded !== "") typing.restart()
        }
        Keys.onEscapePressed: root.back()
      }
    }
  }
}
