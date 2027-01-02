pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core/Emoji.js" as Emoji

// The launcher's emoji picker (">emoji "): Omarchy's emoji list and its insert
// command, as its own picker uses them, with the fork's categories, skin
// tones, recents and favourites on top (core/Emoji.js). Those three are kept
// in $XDG_STATE_HOME/omacale/emoji.json. Nothing is read until the picker is
// first opened.
QtObject {
  id: root

  readonly property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"
  readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omacale"
  property bool wanted: false
  property bool dirMade: false
  property bool failed: false
  property bool stateReady: false
  property var items: []
  property var state: Emoji.parseState("")

  readonly property var categories: Emoji.CATEGORIES
  readonly property var toneSamples: Emoji.TONES.map((t, i) => Emoji.withTone("✋", i))

  function load() { wanted = true }
  function rows(cat, query) { return Emoji.rows(items, cat, query, state) }
  function shown(item) { return item ? Emoji.withTone(item.emoji, state.tone) : "" }
  function isFavourite(item) { return !!item && state.favourites.indexOf(item.emoji) >= 0 }

  // As Omarchy's picker: into the window the launcher was opened over.
  function insert(item) {
    if (!item) return
    Quickshell.execDetached([omarchyPath + "/bin/omarchy-menu-emoji-insert", shown(item)])
    save(Emoji.used(state, item.emoji))
  }
  function copy(item) {
    if (!item) return
    Quickshell.execDetached(["wl-copy", "--", shown(item)])
    save(Emoji.used(state, item.emoji))
  }
  function toggleFavourite(item) { if (item) save(Emoji.toggled(state, item.emoji)) }
  function setTone(tone) { save(Object.assign({}, state, { tone: tone })) }
  function cycleTone() { setTone((state.tone + 1) % Emoji.TONES.length) }

  function save(next) {
    state = next
    // Not before the file was read: that would throw away what it holds.
    if (stateReady) stateFile.setText(JSON.stringify(next) + "\n")
  }

  property FileView listFile: FileView {
    path: root.wanted ? root.omarchyPath + "/shell/plugins/emojis/emojis.json" : ""
    printErrors: false
    onLoaded: { root.items = Emoji.parse(text()); root.failed = root.items.length === 0 }
    onLoadFailed: if (path !== "") root.failed = true
  }
  property Process mkdir: Process {
    running: root.wanted && !root.dirMade
    command: ["mkdir", "-p", root.dir]
    onExited: root.dirMade = true
  }
  property FileView stateFile: FileView {
    path: root.dirMade ? root.dir + "/emoji.json" : ""
    atomicWrites: true
    printErrors: false
    onLoaded: { if (!root.stateReady) root.state = Emoji.parseState(text()); root.stateReady = true }
    onLoadFailed: err => { if (path !== "" && err === FileViewError.FileNotFound) root.stateReady = true }
  }
}
