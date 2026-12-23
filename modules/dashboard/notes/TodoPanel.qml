import QtQuick
import QtQuick.Layouts
import "../../.."

// The fork's TodoPanel.qml: the to-do list, its bin, a row to add one with,
// and the open to-do in place of all of it.
GlassCard {
  id: root
  property bool bin: false
  property bool adding: false
  property bool dating: false
  property string newDue: ""
  property bool newHabit: false
  property bool sure: false
  readonly property bool open: NotesStore.todoId !== ""
  // Wants the wider half.
  readonly property bool picking: (adding && dating) || (open && detail.picking)

  radius: Tk.rounding.large

  onOpenChanged: if (open) stopAdding()
  function startAdding() {
    newDue = ""
    newHabit = false
    dating = false
    input.text = ""
    adding = true
  }
  function stopAdding() { adding = false; dating = false }
  function add() {
    if (input.text.trim() === "") return
    NotesStore.addTodo(input.text, newDue, newHabit)
    stopAdding()
  }
  function commit() { if (open) detail.commit() }
  function takeFocus() { if (open) detail.takeFocus(); else input.forceActiveFocus() }
  function back() { if (open) detail.back(); else if (dating) dating = false; else stopAdding() }
  Timer { id: sureTimer; interval: 3000; onTriggered: root.sure = false }

  component Chip: Rectangle {
    id: chip
    property string icon
    property string label: ""
    property bool on: false
    property bool set: false
    signal clicked()
    Layout.alignment: Qt.AlignVCenter
    implicitHeight: Tk.px(26)
    implicitWidth: label !== "" ? chipRow.implicitWidth + Tk.px(14) : implicitHeight
    radius: height / 2
    color: on ? Colours.m3primary : set ? Colours.m3surfaceContainerHighest : "transparent"
    border.width: 1
    border.color: on ? Colours.m3primary : Qt.alpha(set ? Colours.m3primary : Colours.m3outlineVariant, 0.5)
    clip: true
    Behavior on implicitWidth { Anim {} }
    Behavior on color { CAnim {} }
    readonly property color onColour: on ? Colours.m3onPrimary : set ? Colours.m3primary : Colours.m3onSurfaceVariant
    StateLayer { color: chip.onColour; onClicked: chip.clicked() }
    Row {
      id: chipRow
      anchors.centerIn: parent
      spacing: Tk.px(4)
      MIcon { anchors.verticalCenter: parent.verticalCenter; text: chip.icon; size: Tk.label.large; color: chip.onColour }
      MText { visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; text: chip.label; font.pointSize: Tk.label.small; color: chip.onColour }
    }
  }
  component Heading: RowLayout {
    property string icon
    property string text
    property color colour: Colours.m3onSurfaceVariant
    Layout.topMargin: Tk.px(4)
    spacing: Tk.px(6)
    MIcon { text: parent.icon; color: parent.colour }
    MText { text: parent.text; font.pointSize: Tk.label.medium; color: parent.colour }
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: Tk.padding.large
    spacing: Tk.spacing.small
    visible: !root.open

    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      MText { text: root.bin ? "Trash" : "To-do"; font.pointSize: Tk.title.medium; weight: Font.Medium }
      NotePill {
        visible: NotesStore.ready
        text: root.bin ? String(NotesStore.habitsDone.length + NotesStore.binned.length) : NotesStore.active.length ? NotesStore.active.length + " left" : "All done"
      }
      Item { Layout.fillWidth: true }
      IconButton {
        visible: !root.bin
        type: NotesStore.todoSortMode === "date" ? "filled" : "tonal"
        icon: NotesStore.todoSortMode === "date" ? "calendar_month" : "sort"
        disabled: !NotesStore.ready
        onClicked: NotesStore.setSort(NotesStore.todoSortMode === "date" ? "latest" : "date")
      }
      IconButton {
        visible: root.bin && NotesStore.binned.length > 0
        type: "tonal"
        icon: root.sure ? "check" : "delete_sweep"
        inactiveColour: root.sure ? Colours.m3error : Colours.m3secondaryContainer
        inactiveOnColour: root.sure ? Colours.m3onError : Colours.m3onSecondaryContainer
        onClicked: {
          root.sure = !root.sure
          if (root.sure) sureTimer.restart()
          else NotesStore.emptyBin()
        }
      }
      IconButton {
        type: root.bin ? "filled" : "tonal"
        icon: root.bin ? "checklist" : "delete"
        onClicked: { root.stopAdding(); root.sure = false; root.bin = !root.bin }
      }
      IconButton {
        visible: !root.bin
        type: root.adding ? "text" : "filled"
        icon: root.adding ? "close" : "add"
        disabled: !NotesStore.ready
        onClicked: if (root.adding) root.stopAdding(); else root.startAdding()
      }
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.fillHeight: root.dating
      visible: root.adding
      implicitHeight: Tk.px(44)
      radius: Tk.rounding.medium
      color: Colours.m3surfaceContainerHigh
      clip: true

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tk.px(6)
        spacing: Tk.px(4)
        RowLayout {
          Layout.fillWidth: true
          Layout.leftMargin: Tk.px(4)
          spacing: Tk.px(4)
          Item {
            Layout.fillWidth: true
            implicitHeight: Tk.px(32)
            MTextField {
              id: input
              anchors.fill: parent
              clip: true
              maximumLength: 300
              font.pointSize: Tk.body.medium
              onAccepted: root.add()
              Keys.onEscapePressed: root.back()
            }
            MText {
              visible: input.text === "" && input.preeditText === ""
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width
              text: "Add a new to-do…"
              font.pointSize: Tk.body.medium
              color: Colours.m3onSurfaceVariant
              elide: Text.ElideRight
            }
          }
          Chip {
            icon: "repeat"
            label: root.newHabit ? "Repeating" : ""
            on: root.newHabit
            onClicked: { root.newHabit = !root.newHabit; if (root.newHabit) { root.newDue = ""; root.dating = false } input.forceActiveFocus() }
          }
          Chip {
            readonly property var due: NotesStore.due(root.newDue)
            icon: due ? "event" : "calendar_today"
            label: due ? due.label : root.dating ? "Date" : ""
            on: root.dating
            set: due !== null
            onClicked: { root.newHabit = false; root.dating = !root.dating; input.forceActiveFocus() }
          }
          IconButton { type: "text"; icon: "check"; iconSize: Tk.iconSize.small; Layout.preferredWidth: Tk.px(28); Layout.preferredHeight: Tk.px(28); onClicked: root.add() }
        }
        TodoDatePicker {
          Layout.fillWidth: true
          Layout.fillHeight: true
          visible: root.dating
          value: root.newDue
          onPicked: day => { root.newDue = day; input.forceActiveFocus() }
          onCancelled: { root.dating = false; input.forceActiveFocus() }
        }
      }
    }

    FadeFlickable {
      id: view
      Layout.fillWidth: true
      Layout.fillHeight: true
      visible: !root.dating
      fadeAmount: 0.08
      clip: true
      contentHeight: list.implicitHeight
      ColumnLayout {
        id: list
        width: view.width
        spacing: Tk.px(2)
        NotesEmpty {
          visible: root.bin ? NotesStore.habitsDone.length + NotesStore.binned.length === 0 : NotesStore.active.length === 0
          icon: NotesStore.broken ? "error" : root.bin ? "auto_delete" : "check_circle"
          title: NotesStore.broken ? "To-dos can't be read" : root.bin ? "Trash is empty" : "All clear for today"
          subtitle: NotesStore.broken ? "" : root.bin ? "Completed and removed tasks will appear here" : "Press + to add a task"
        }
        Repeater {
          model: root.bin ? [] : NotesStore.active
          TodoRow { required property var modelData; todo: modelData; Layout.fillWidth: true }
        }
        Heading { visible: root.bin && NotesStore.habitsDone.length > 0; icon: "repeat"; text: "Repeating habits (" + NotesStore.habitsDone.length + ")"; colour: Colours.m3tertiary }
        Repeater {
          model: root.bin ? NotesStore.habitsDone : []
          TodoRow { required property var modelData; todo: modelData; binned: true; Layout.fillWidth: true }
        }
        Heading { visible: root.bin && NotesStore.binned.length > 0; icon: "delete"; text: "General (" + NotesStore.binned.length + ")" }
        Repeater {
          model: root.bin ? NotesStore.binned : []
          TodoRow { required property var modelData; todo: modelData; binned: true; Layout.fillWidth: true }
        }
      }
    }
  }

  TodoDetail {
    id: detail
    anchors.fill: parent
    anchors.margins: Tk.padding.large
    visible: root.open
  }
}
