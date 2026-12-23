import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/NotesModel.js" as M

// One to-do (the fork's TodoPanel.qml row). Ticking or binning it strikes it
// out with a wavy line and folds the row away before the list changes.
Item {
  id: root
  property var todo
  property bool binned: false
  readonly property bool habit: !!todo.repeating
  readonly property var due: NotesStore.due(todo.due)

  // "" | "done" | "bin": on its way out.
  property string leaving: ""
  property bool finished: false
  property real struck: 0
  property real fold: 1

  function leave(how) {
    if (leaving !== "") return
    leaving = how
    out.start()
  }
  function finish() {
    if (finished || leaving === "") return
    finished = true
    NotesStore.finishLater(todo.id, leaving === "bin")
  }
  Component.onDestruction: finish()

  implicitHeight: Tk.px(38) * fold
  opacity: Math.min(1, fold * 1.6 - 0.6)
  clip: true

  SequentialAnimation {
    id: out
    NumberAnimation { target: root; property: "struck"; to: 1; duration: 400 * Tk.animScale; easing.type: Easing.OutCubic }
    NumberAnimation { target: root; property: "fold"; to: 0; duration: 400 * Tk.animScale; easing.type: Easing.InOutQuad }
    ScriptAction { script: root.finish() }
  }

  HoverHandler { id: hover }

  RowLayout {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: Tk.px(4)
    height: Tk.px(38)
    spacing: Tk.spacing.small

    TaskCheck {
      Layout.alignment: Qt.AlignVCenter
      checked: root.binned || root.leaving === "done"
      shape: M.taskShape(root.todo)
      onClicked: if (root.binned) NotesStore.restoreTodo(root.todo.id); else root.leave("done")
    }

    Item {
      id: body
      Layout.fillWidth: true
      Layout.fillHeight: true
      StateLayer {
        radius: Tk.rounding.small
        onClicked: if (root.leaving === "") NotesStore.todoId = root.todo.id
      }
      // A long title slides along under the pointer.
      Item {
        id: lane
        anchors.fill: parent
        anchors.leftMargin: Tk.px(4)
        anchors.rightMargin: Tk.px(4)
        clip: true
        readonly property bool sliding: hover.hovered && title.implicitWidth > width && root.leaving === ""
        MText {
          id: title
          anchors.verticalCenter: parent.verticalCenter
          width: lane.sliding ? implicitWidth : lane.width
          text: String(root.todo.title || "").replace(/\s*\n\s*/g, " ")
          font.pointSize: Tk.body.medium
          color: root.binned || root.leaving !== "" ? Colours.m3onSurfaceVariant : Colours.m3onSurface
          opacity: root.leaving !== "" ? 0.5 : root.binned ? 0.7 : 1
          elide: lane.sliding ? Text.ElideNone : Text.ElideRight
          Behavior on opacity { Anim { type: "effects" } }
          SequentialAnimation on x {
            running: lane.sliding
            loops: Animation.Infinite
            onStopped: title.x = 0
            PropertyAction { value: 0 }
            PauseAnimation { duration: 500 }
            NumberAnimation { to: Math.min(0, lane.width - title.implicitWidth); duration: Math.max(1200, (title.implicitWidth - lane.width) * 25) }
            PauseAnimation { duration: 900 }
          }
        }
        WavyLine {
          visible: root.binned || root.leaving !== ""
          anchors.verticalCenter: title.verticalCenter
          x: title.x
          readonly property real full: Math.min(title.implicitWidth, lane.width)
          width: full * (root.leaving !== "" ? root.struck : 1)
          height: Tk.px(12)
          fullLength: full
          frequency: Math.max(2, Math.round(full / 24))
          lineWidth: 2
          amplitude: root.leaving !== "" ? 1.5 : 1.1
          period: 500
          running: root.leaving !== ""
          color: root.leaving === "bin" ? Colours.m3error : root.leaving === "done" ? Colours.m3primary : Colours.m3onSurfaceVariant
          opacity: root.leaving !== "" ? 1 : 0.7
        }
      }
    }

    NotePill {
      visible: !root.binned && root.habit
      kind: "habit"
      flame: (root.todo.streak || 0) > 0
      burning: hover.hovered
      text: flame ? String(root.todo.streak) : "Repeating"
    }
    NotePill { visible: root.binned && root.habit; kind: "resets"; text: NotesStore.resetsIn }
    NotePill {
      visible: !root.binned && !root.habit && root.due !== null
      kind: root.due ? root.due.status : ""
      text: root.due ? root.due.label : ""
    }

    // Always takes its place, so the row doesn't move under the pointer.
    IconButton {
      Layout.preferredWidth: Tk.px(28)
      Layout.preferredHeight: Tk.px(28)
      type: "text"
      iconSize: Tk.iconSize.small
      icon: root.binned ? "restore" : "close"
      opacity: hover.hovered || stateLayer.focused ? 1 : 0.01
      onClicked: if (root.binned) NotesStore.restoreTodo(root.todo.id); else root.leave("bin")
      Behavior on opacity { Anim { type: "fastEffects" } }
    }
  }
}
