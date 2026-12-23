import QtQuick
import QtQuick.Layouts
import "../../.."

// The fork's NotesPanel.qml: pinned notes, then the others, as cards; more
// than four of either are stacked behind the fourth. An open note takes over.
GlassCard {
  id: root
  property string section: ""        // "" | pinned | others: one of them in full
  readonly property bool open: NotesStore.noteId !== ""
  readonly property bool editing: open && detail.editing
  readonly property bool list: NotesStore.viewMode === "list"
  radius: Tk.rounding.large

  readonly property int shown: section === "pinned" ? NotesStore.pinned.length : section === "others" ? NotesStore.others.length : NotesStore.notes.length
  onShownChanged: if (shown === 0) section = ""

  function commit() { if (open) detail.commit() }
  function takeFocus() { return open && detail.takeFocus() }
  function back() { if (open) detail.back() }

  component Section: ColumnLayout {
    id: sec
    property string name
    property var notes
    readonly property bool stack: root.section === "" && notes.length > 4
    readonly property var shownNotes: stack ? notes.slice(0, 4) : notes
    visible: notes.length > 0 && (root.section === "" || root.section === name)
    Layout.fillWidth: true
    spacing: Tk.spacing.small
    Row {
      visible: root.section === "" && NotesStore.pinned.length > 0
      spacing: Tk.px(4)
      MIcon { visible: sec.name === "pinned"; anchors.verticalCenter: parent.verticalCenter; text: "push_pin"; color: Colours.m3primary }
      MText { anchors.verticalCenter: parent.verticalCenter; text: sec.name === "pinned" ? "PINNED" : "OTHERS"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
    }
    // The width comes from outside the Grid: directly in the layout, it and
    // the cards sized from it resize each other without end.
    Item {
      id: lane
      Layout.fillWidth: true
      implicitHeight: grid.implicitHeight
      Grid {
        id: grid
        columns: root.list ? 1 : 2
        spacing: Tk.spacing.small
        Repeater {
          model: sec.shownNotes
          NoteCard {
            required property var modelData
            required property int index
            width: Math.floor((lane.width - grid.spacing * (grid.columns - 1)) / grid.columns)
            note: modelData
            list: root.list
            more: sec.stack && index === 3 ? sec.notes.length - 4 : 0
            onClicked: if (more > 0) root.section = sec.name; else NotesStore.noteId = modelData.id
          }
        }
      }
    }
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: Tk.padding.large
    spacing: Tk.spacing.small
    visible: opacity > 0.001
    enabled: !root.open
    opacity: root.open ? 0 : 1
    Behavior on opacity { Anim { type: "effects" } }

    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      IconButton { visible: root.section !== ""; type: "tonal"; icon: "arrow_back"; onClicked: root.section = "" }
      MText { text: root.section === "pinned" ? "Pinned notes" : root.section === "others" ? "Other notes" : "Notes"; font.pointSize: Tk.title.medium; weight: Font.Medium }
      NotePill { visible: NotesStore.ready; text: String(root.shown) }
      Item { Layout.fillWidth: true }
      IconButton {
        type: root.list ? "tonal" : "filled"
        icon: root.list ? "view_list" : "grid_view"
        disabled: !NotesStore.ready
        onClicked: NotesStore.setViewMode(root.list ? "grid" : "list")
      }
      IconButton { icon: "add"; disabled: !NotesStore.ready; onClicked: NotesStore.newNote() }
    }

    FadeFlickable {
      id: view
      Layout.fillWidth: true
      Layout.fillHeight: true
      fadeAmount: 0.08
      clip: true
      contentHeight: col.implicitHeight
      ColumnLayout {
        id: col
        width: view.width
        spacing: Tk.spacing.medium
        NotesEmpty {
          visible: NotesStore.notes.length === 0
          icon: NotesStore.broken ? "error" : "sticky_note_2"
          title: NotesStore.broken ? "Notes can't be read" : "No notes yet"
          subtitle: NotesStore.broken ? NotesStore.dir + "/notes.json is damaged. It has been left as it is: fix or move it, then restart the shell"
            : "Press + to jot down thoughts, ideas or reminders"
        }
        Section { name: "pinned"; notes: NotesStore.pinned }
        Section { name: "others"; notes: NotesStore.others }
        Item { implicitHeight: Tk.padding.medium }
      }
    }
  }

  NoteDetail {
    id: detail
    anchors.fill: parent
    anchors.margins: Tk.padding.large
    visible: opacity > 0.001
    enabled: root.open
    opacity: root.open ? 1 : 0
    Behavior on opacity { Anim { type: "effects" } }
  }
}
