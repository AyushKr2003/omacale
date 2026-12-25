import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../core/NotesModel.js" as M

// The fork's widgets/TodoWidget.qml, on NotesStore. Typing is unavailable on
// the desktop, so adding opens the dashboard's Notes tab when it is on.
Item {
  id: root
  property var card
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property string dayKey: Qt.formatDate(clock.date, "yyyy-MM-dd")
  onDayKeyChanged: NotesStore.refresh()
  readonly property bool shown: !!card && !!card.host && card.host.shown && visible
  onShownChanged: if (shown) NotesStore.refresh()

  readonly property bool canOpenNotes: Config.o.dashboard.enabled && Config.o.dashboard.tabs.notes
  readonly property var openTodos: NotesStore.active
  readonly property int openCount: openTodos.length
  readonly property int doneCount: NotesStore.todos.filter(t => t && t.done).length
  readonly property int totalCount: openCount + doneCount
  readonly property real ratio: totalCount > 0 ? doneCount / totalCount : 1
  readonly property bool allDone: openCount === 0 && totalCount > 0

  // Into the bin, where they can be restored: emptying it for good is the
  // dashboard's, which asks first. Habits stay, they are back tomorrow.
  readonly property var finished: NotesStore.todos.filter(t => t && t.done && !t.repeating).map(t => t.id)
  function clearDone() { for (const id of finished.slice()) NotesStore.binTodo(id) }
  function openNotes() { if (card && card.host && canOpenNotes) card.host.drawerRequested("dashboard", "notes") }

  component Line: MText { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small) }

  component TaskItem: Item {
    id: row
    required property var modelData
    readonly property bool habit: !!modelData.repeating
    readonly property var due: NotesStore.due(modelData.due)
    property string leaving: ""
    property string leavingId: ""
    property bool finished: false
    property real struck: 0
    property real fold: 1

    function leave(how) {
      if (leaving !== "" || !root.card.locked) return
      leaving = how
      leavingId = modelData.id
      outAnim.start()
    }
    function finish() {
      if (finished || leaving === "" || leavingId === "") return
      finished = true
      NotesStore.finishLater(leavingId, leaving === "bin")
    }
    Component.onDestruction: finish()

    width: parent ? parent.width : 0
    height: root.card.px(36) * fold
    opacity: Math.min(1, fold * 1.6 - 0.6)
    clip: true

    SequentialAnimation {
      id: outAnim
      Anim { target: row; property: "struck"; to: 1; type: "standardLarge" }
      Anim { target: row; property: "fold"; to: 0; type: "emphasizedLarge" }
      ScriptAction { script: row.finish() }
    }

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      height: root.card.px(36)
      radius: Tk.rounding.medium
      color: rowHover.hovered ? root.card.innerStrong : root.card.inner
      border.width: 1
      border.color: root.card.innerRim
      HoverHandler { id: rowHover; enabled: root.card.locked }

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.card.px(8)
        anchors.rightMargin: root.card.px(6)
        spacing: root.card.px(8)

        Item {
          Layout.preferredWidth: root.card.px(20)
          Layout.preferredHeight: root.card.px(20)
          Layout.alignment: Qt.AlignVCenter
          StateLayer { id: checkState; enabled: root.card.locked; radius: width / 2; onClicked: row.leave("done") }
          MShape {
            anchors.centerIn: parent
            implicitSize: root.card.px(17)
            shape: row.leaving === "done" ? M.taskShape(row.modelData) : "square"
            color: row.leaving === "done" ? Colours.m3primary : "transparent"
            strokeColor: row.leaving === "done" || checkState.containsMouse ? Colours.m3primary : Colours.m3outline
            strokeWidth: row.leaving === "done" ? 0 : 1.5
            MIcon {
              anchors.centerIn: parent
              text: "check"
              size: root.card.pt(Tk.label.small)
              color: Colours.m3onPrimary
              opacity: row.leaving === "done" ? 1 : 0
              Behavior on opacity { Anim { type: "fastEffects" } }
            }
          }
        }

        Item {
          id: lane
          Layout.fillWidth: true
          Layout.fillHeight: true
          Layout.minimumWidth: 0
          clip: true
          MText {
            id: titleText
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            text: String(row.modelData.title || "").replace(/\s*\n\s*/g, " ")
            font.pointSize: root.card.pt(Tk.body.small)
            color: row.leaving !== "" ? Colours.m3onSurfaceVariant : Colours.m3onSurface
            opacity: row.leaving !== "" ? 0.55 : 1
            elide: Text.ElideRight
            maximumLineCount: 1
          }
          WavyLine {
            visible: row.leaving !== ""
            anchors.verticalCenter: titleText.verticalCenter
            readonly property real full: Math.min(titleText.implicitWidth, lane.width)
            width: full * row.struck
            height: root.card.px(10)
            fullLength: full
            frequency: Math.max(2, Math.round(full / 22))
            lineWidth: 2
            amplitude: 1.3
            period: 500
            running: row.leaving !== ""
            color: row.leaving === "bin" ? Colours.m3error : Colours.m3primary
          }
        }

        Rectangle {
          visible: row.due !== null && !row.habit && root.card.size !== "2x1"
          Layout.maximumWidth: root.card.px(74)
          implicitWidth: Math.min(Layout.maximumWidth, dueLabel.implicitWidth + root.card.px(10))
          implicitHeight: root.card.px(18)
          radius: height / 2
          color: row.due && row.due.status === "overdue" ? root.card.tone(Colours.m3errorContainer)
            : row.due && row.due.status === "today" ? root.card.tone(Colours.m3primaryContainer) : root.card.innerStrong
          MText {
            id: dueLabel
            anchors.centerIn: parent
            width: Math.min(implicitWidth, Math.max(0, parent.width - root.card.px(6)))
            text: row.due ? row.due.label : ""
            font.pointSize: root.card.pt(Tk.label.small)
            color: row.due && row.due.status === "overdue" ? Colours.m3onErrorContainer
              : row.due && row.due.status === "today" ? Colours.m3onPrimaryContainer : Colours.m3onSurfaceVariant
            elide: Text.ElideRight
          }
        }

        MIcon {
          visible: row.habit && !(rowHover.hovered && root.card.locked)
          text: "repeat"
          size: root.card.pt(Tk.iconSize.small)
          color: (row.modelData.streak || 0) > 0 ? Colours.m3tertiary : Colours.m3onSurfaceVariant
        }

        IconButton {
          visible: rowHover.hovered && root.card.locked
          type: "text"
          icon: "close"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(3)
          onClicked: row.leave("bin")
        }
      }
    }
  }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "1x1" ? tile : listCard
  }

  Component {
    id: tile
    Item {
      ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        spacing: root.card.px(3)
        Item {
          Layout.alignment: Qt.AlignHCenter
          Layout.preferredWidth: root.card.px(root.card.shaped ? 58 : 68)
          Layout.preferredHeight: Layout.preferredWidth
          CircularProgress {
            anchors.fill: parent
            implicitSize: parent.width
            strokeWidth: Math.max(3, root.card.px(5))
            value: root.ratio
            fgColour: root.allDone ? Colours.m3tertiary : Colours.m3primary
            bgColour: root.card.track
          }
          MText {
            anchors.centerIn: parent
            text: root.openCount
            font.family: Tk.clock
            font.pointSize: root.card.pt(Tk.font(root.card.shaped ? 20 : 24))
            axes: ({ "tnum": 1 })
            weight: Font.Bold
          }
        }
        Line {
          horizontalAlignment: Text.AlignHCenter
          text: NotesStore.broken ? "Unreadable" : root.allDone ? "All done" : root.openCount === 0 ? "No tasks" : root.openCount === 1 ? "task left" : "tasks left"
          weight: Font.DemiBold
          color: root.allDone ? Colours.m3tertiary : Colours.m3onSurfaceVariant
        }
      }
    }
  }

  Component {
    id: listCard
    ColumnLayout {
      id: cardCol
      readonly property bool narrow: root.card.size === "2x1"
      spacing: root.card.px(root.card.size === "1x2" ? 6 : 8)

      RowLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.px(6)
        MIcon { text: "checklist"; size: root.card.pt(Tk.iconSize.medium); color: Colours.m3primary }
        Line { text: "To-dos"; font.pointSize: root.card.pt(Tk.title.small); weight: Font.DemiBold }
        Rectangle {
          visible: root.totalCount > 0 && !cardCol.narrow
          implicitWidth: cntText.implicitWidth + root.card.px(12)
          implicitHeight: root.card.px(20)
          radius: height / 2
          color: root.card.tone(root.allDone ? Colours.m3tertiaryContainer : Colours.m3primaryContainer)
          MText {
            id: cntText
            anchors.centerIn: parent
            text: root.doneCount + "/" + root.totalCount
            font.pointSize: root.card.pt(Tk.label.small)
            color: root.allDone ? Colours.m3onTertiaryContainer : Colours.m3onPrimaryContainer
          }
        }
        IconButton {
          visible: !cardCol.narrow && root.finished.length > 0
          type: "text"
          icon: "delete_sweep"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(4)
          disabled: !root.card.locked
          onClicked: root.clearDone()
        }
        IconButton {
          visible: root.canOpenNotes
          type: "tonal"
          icon: "add"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(4)
          disabled: !root.card.locked
          onClicked: root.openNotes()
        }
      }

      MProgress {
        visible: root.card.size !== "1x2" && root.totalCount > 0
        Layout.fillWidth: true
        implicitHeight: Math.max(4, root.card.px(7))
        value: root.ratio
        fgColour: root.allDone ? Colours.m3tertiary : Colours.m3primary
        bgColour: root.card.track
      }

      Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        ColumnLayout {
          visible: root.openCount === 0
          anchors.centerIn: parent
          width: Math.max(0, parent.width - root.card.px(12))
          spacing: root.card.px(2)
          Line {
            horizontalAlignment: Text.AlignHCenter
            text: NotesStore.broken ? "To-dos can't be read" : root.allDone ? "All done" : "No tasks yet"
            font.pointSize: root.card.pt(Tk.body.small)
            weight: Font.DemiBold
            color: root.allDone ? Colours.m3tertiary : Colours.m3onSurfaceVariant
          }
          MText {
            visible: !NotesStore.broken && root.canOpenNotes && !root.allDone
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            horizontalAlignment: Text.AlignHCenter
            text: "Add one in the Notes tab"
            font.pointSize: root.card.pt(Tk.label.small)
            color: Colours.m3onSurfaceVariant
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
          }
        }
        FadeFlickable {
          id: flick
          visible: root.openCount > 0
          anchors.fill: parent
          fadeAmount: 0.08
          clip: true
          contentHeight: col.implicitHeight
          Column {
            id: col
            width: flick.width
            spacing: root.card.px(5)
            Repeater {
              model: root.openTodos
              TaskItem {}
            }
          }
        }
      }

      Rectangle {
        visible: cardCol.narrow && root.finished.length > 0
        Layout.fillWidth: true
        implicitHeight: root.card.px(24)
        radius: height / 2
        color: root.card.innerStrong
        StateLayer { enabled: root.card.locked; radius: parent.radius; onClicked: root.clearDone() }
        Row {
          anchors.centerIn: parent
          spacing: root.card.px(4)
          MIcon { anchors.verticalCenter: parent.verticalCenter; text: "delete_sweep"; size: root.card.pt(Tk.iconSize.small); color: Colours.m3onSurfaceVariant }
          MText { anchors.verticalCenter: parent.verticalCenter; text: "Clear done"; font.pointSize: root.card.pt(Tk.label.small); color: Colours.m3onSurfaceVariant }
        }
      }
    }
  }
}
