pragma Singleton
import QtQuick
import Quickshell
import "../core/WidgetGrid.js" as G
import ".."

// The desktop widgets' list (background.desktopWidgets.entries, as the
// fork's) and whether they are being arranged. The list is always replaced
// whole; entries this version doesn't know are left in it.
QtObject {
  id: root

  readonly property var cfg: Config.o.background.desktopWidgets
  readonly property bool on: Config.loaded && cfg.enabled
  readonly property var clockCfg: Config.o.background.desktopClock
  readonly property bool clockOn: Config.loaded && clockCfg.enabled
  readonly property var lyricsCfg: Config.o.background.desktopLyrics
  readonly property bool lyricsOn: Config.loaded && lyricsCfg.enabled
  readonly property bool canArrange: on || clockOn || lyricsOn
  // A plain copy: the config's own lists aren't JS arrays.
  readonly property var entries: Array.from(JSON.parse(JSON.stringify(cfg.entries || [])))
  readonly property var shown: entries.filter(e => G.known(e) && e.enabled !== false)
  readonly property var byId: { const m = {}; for (const e of entries) m[e.id] = e; return m }
  // Compared as text, so a change to one widget never rebuilds the others.
  readonly property string idsKey: shown.map(e => e.id).join("\n")
  readonly property var ids: idsKey === "" ? [] : idsKey.split("\n")
  readonly property real scale: Math.max(0.7, Math.min(1.5, cfg.scale))

  property bool editing: false
  property bool picking: false
  property string selected: ""
  onCanArrangeChanged: if (!canArrange) { editing = false; picking = false }
  onOnChanged: if (!on) { picking = false; selected = "" }
  onEditingChanged: if (!editing) selected = ""
  onIdsChanged: if (ids.indexOf(selected) < 0) selected = ""

  function save(list) { Config.set("background.desktopWidgets.entries", list) }
  function patch(id, p) { save(G.patched(entries, id, p)) }
  function add(type, opts) { const next = G.added(entries, type, opts); save(next); return next[next.length - 1].id }
  function duplicate(id) {
    const next = G.duplicated(entries, id)
    if (next.length <= entries.length) return ""
    save(next)
    return next[next.length - 1].id
  }
  function remove(id) { save(G.removed(entries, id)) }
  function isOn(type) { return shown.some(e => G.typeOf(e) === type) }
  function setOn(type, v) { save(G.toggled(entries, type, v)) }
  function copiesOf(type) { return entries.filter(e => G.typeOf(e) === type) }
  function resetClockPos() { Config.set("background.desktopClock.x", -1); Config.set("background.desktopClock.y", -1) }
  function resetLyricsPos() { Config.set("background.desktopLyrics.x", -1); Config.set("background.desktopLyrics.y", -1) }
  function tidy() { save(entries.map(e => Object.assign({}, e, { x: -1, y: -1 }))); resetClockPos(); resetLyricsPos() }
  function arrange(v) { editing = v && canArrange }
}
