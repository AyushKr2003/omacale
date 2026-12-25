import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../core/NotesModel.js" as M

// The fork's widgets/NotesWidget.qml, on NotesStore. Typing is unavailable on
// the desktop, so adding and editing open the dashboard's Notes tab when it is on.
Item {
  id: root
  property var card
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property string dayKey: Qt.formatDate(clock.date, "yyyy-MM-dd")
  onDayKeyChanged: NotesStore.refresh()
  readonly property bool shown: !!card && !!card.host && card.host.shown && visible
  onShownChanged: if (shown) NotesStore.refresh()

  readonly property bool canOpenNotes: Config.o.dashboard.enabled && Config.o.dashboard.tabs.notes
  readonly property var sortedNotes: {
    const p = NotesStore.pinned.slice().sort((a, b) => (b.updatedAt || 0) - (a.updatedAt || 0))
    const o = NotesStore.others.slice().sort((a, b) => (b.updatedAt || 0) - (a.updatedAt || 0))
    return p.concat(o)
  }
  readonly property string chosenId: card && card.entry && card.entry.options && card.entry.options.noteId ? String(card.entry.options.noteId) : ""
  readonly property int activeIndex: {
    if (!sortedNotes.length) return -1
    const i = sortedNotes.findIndex(n => n.id === chosenId)
    return i >= 0 ? i : 0
  }
  readonly property var activeNote: activeIndex >= 0 ? sortedNotes[activeIndex] : null
  readonly property color accent: activeNote && activeNote.color && activeNote.color !== "none" ? NotesStore.accent(activeNote.color) : Colours.m3primary
  readonly property string noteTitle: activeNote ? (String(activeNote.title || "").trim() || "Untitled note") : "Notes"
  readonly property string rawBody: activeNote ? String(activeNote.body || "") : ""
  readonly property bool hasBody: rawBody.trim() !== ""

  function step(d) {
    if (sortedNotes.length <= 1 || !card || !card.locked) return
    const next = (activeIndex + d + sortedNotes.length) % sortedNotes.length
    DeskWidgets.patch(card.modelData, { options: { noteId: sortedNotes[next].id } })
  }
  function togglePin() {
    if (!activeNote || !card || !card.locked) return
    NotesStore.updateNote(activeNote.id, { pinned: !activeNote.pinned })
  }
  // The tab puts its open note away when it closes, so this one is shown.
  function openNotes(add) {
    if (!card || !card.host || !canOpenNotes) return
    if (add) NotesStore.newNote()
    else NotesStore.noteId = activeNote ? activeNote.id : ""
    card.host.drawerRequested("dashboard", "notes")
  }

  component Line: MText { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small) }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "1x1" ? tile : noteCard
  }

  Component {
    id: tile
    Item {
      ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        spacing: root.card.px(3)
        RowLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.card.px(4)
          MShape { implicitSize: root.card.px(12); shape: "cookie4"; color: root.accent }
          Line {
            text: root.noteTitle
            font.pointSize: root.card.pt(Tk.label.medium)
            weight: Font.Bold
          }
          MIcon { visible: !!root.activeNote && !!root.activeNote.pinned; text: "push_pin"; size: root.card.pt(Tk.label.medium); color: root.accent }
        }
        MText {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: NotesStore.broken ? "Notes can't be read" : !root.activeNote ? "No notes yet" : root.hasBody ? M.snippet(root.rawBody) : "Empty note"
          font.pointSize: root.card.pt(Tk.label.small)
          color: root.hasBody ? Colours.m3onSurface : Colours.m3onSurfaceVariant
          wrapMode: Text.WordWrap
          maximumLineCount: root.card.shaped ? 3 : 4
          elide: Text.ElideRight
        }
      }
      StateLayer {
        enabled: root.card.locked && root.sortedNotes.length > 1
        radius: root.card.shaped ? width / 2 : Tk.rounding.extraLarge
        onClicked: root.step(1)
      }
    }
  }

  Component {
    id: noteCard
    ColumnLayout {
      id: cardCol
      readonly property bool narrow: root.card.size === "2x1"
      spacing: root.card.px(root.card.size === "1x2" ? 4 : 6)

      RowLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.px(4)
        MShape { implicitSize: root.card.px(13); shape: "cookie4"; color: root.accent }
        Line {
          text: root.noteTitle
          font.pointSize: root.card.pt(cardCol.narrow ? Tk.label.large : Tk.title.small)
          weight: Font.Bold
        }
        IconButton {
          visible: !cardCol.narrow && root.sortedNotes.length > 1
          type: "text"
          icon: "chevron_left"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(3)
          disabled: !root.card.locked
          onClicked: root.step(-1)
        }
        IconButton {
          visible: !cardCol.narrow && root.sortedNotes.length > 1
          type: "text"
          icon: "chevron_right"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(3)
          disabled: !root.card.locked
          onClicked: root.step(1)
        }
        IconButton {
          visible: !cardCol.narrow && !!root.activeNote
          type: "text"
          icon: "push_pin"
          activeColour: "transparent"
          iconFill: root.activeNote && root.activeNote.pinned ? 1 : 0
          checked: !!(root.activeNote && root.activeNote.pinned)
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(3)
          disabled: !root.card.locked
          onClicked: root.togglePin()
        }
        IconButton {
          visible: root.canOpenNotes && !!root.activeNote
          type: "tonal"
          icon: "edit"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(4)
          disabled: !root.card.locked
          onClicked: root.openNotes(false)
        }
        IconButton {
          visible: !cardCol.narrow && root.canOpenNotes
          type: "text"
          icon: "add"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(3)
          disabled: !root.card.locked
          onClicked: root.openNotes(true)
        }
      }

      FadeFlickable {
        id: bodyFlick
        Layout.fillWidth: true
        Layout.fillHeight: true
        fadeAmount: 0.08
        clip: true
        contentHeight: bodyText.implicitHeight
        MText {
          id: bodyText
          width: bodyFlick.width
          // Same untrusted-input guard as MarkdownView.qml: M.inline keeps HTML
          // and images as plain text, and links only open http(s) or mailto.
          text: NotesStore.broken ? "Notes can't be read"
            : !root.activeNote ? (root.canOpenNotes ? "Open the Notes tab to create one" : "No notes yet")
            : root.hasBody ? M.inline(root.rawBody, String(Qt.alpha(root.accent, 1)))
            : "Empty note"
          textFormat: root.activeNote && root.hasBody ? Text.MarkdownText : Text.PlainText
          linkColor: root.accent
          onLinkActivated: url => { if (/^(https?|mailto):/i.test(url)) Qt.openUrlExternally(url) }
          font.pointSize: root.card.pt(Tk.body.small)
          color: root.hasBody ? Colours.m3onSurface : Colours.m3onSurfaceVariant
          wrapMode: Text.Wrap
        }
      }

      RowLayout {
        visible: cardCol.narrow
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.px(2)
        IconButton {
          visible: root.sortedNotes.length > 1
          type: "text"
          icon: "chevron_left"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(3)
          disabled: !root.card.locked
          onClicked: root.step(-1)
        }
        MText {
          visible: root.sortedNotes.length > 1
          text: (root.activeIndex + 1) + "/" + root.sortedNotes.length
          font.pointSize: root.card.pt(Tk.label.small)
          color: Colours.m3onSurfaceVariant
        }
        IconButton {
          visible: root.sortedNotes.length > 1
          type: "text"
          icon: "chevron_right"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(3)
          disabled: !root.card.locked
          onClicked: root.step(1)
        }
        Item { Layout.fillWidth: true }
        IconButton {
          visible: !!root.activeNote
          type: "text"
          icon: "push_pin"
          activeColour: "transparent"
          iconFill: root.activeNote && root.activeNote.pinned ? 1 : 0
          checked: !!(root.activeNote && root.activeNote.pinned)
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(3)
          disabled: !root.card.locked
          onClicked: root.togglePin()
        }
        IconButton {
          visible: root.canOpenNotes
          type: "text"
          icon: "add"
          iconSize: root.card.pt(Tk.iconSize.small)
          padding: root.card.px(3)
          disabled: !root.card.locked
          onClicked: root.openNotes(true)
        }
      }
    }
  }
}
