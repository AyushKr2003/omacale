.pragma library

// What the launcher searches, ranks and keeps, as plain functions so
// tests/test-launcher-search.js runs them under node. Launcher.qml,
// WallpaperList.qml and services/AppUsage.qml call these.

// ---------------------------------------------------------------- matching
// Tiers, best first. The first six are what the launcher always had; fuzzy
// matches take a number from FUZZY up to FUZZY + 1, so they rank below every
// one of them.
var FUZZY = 6

function tier(text, q) {
  if (text === q) return 0
  if (text.startsWith(q)) return 1
  if (text.split(/\s+/).some(function (w) { return w.startsWith(q) })) return 2
  if (text.indexOf(q) >= 0) return 3
  return -1
}

// The launcher's own scoring of one app against a lower-cased, trimmed query,
// moved here unchanged: -1 is no match.
function scoreName(e, q) { return tier(e.name.toLowerCase(), q) }

function scoreApp(e, q) {
  var s = scoreName(e, q)
  if (s >= 0) return s
  if ((e.genericName || "").toLowerCase().indexOf(q) >= 0) return 4
  if ((e.keywords || []).join(" ").toLowerCase().indexOf(q) >= 0) return 5
  return -1
}

function isWordStart(text, i) {
  if (i === 0) return true
  var c = text.charCodeAt(i - 1)
  // Not a letter or digit: a space, dash, dot, slash...
  return !((c >= 48 && c <= 57) || (c >= 97 && c <= 122) || c > 127)
}

// How well the letters of `q` in order fit `text` (both lower case): 0 when
// they don't, else up to 1 -- higher when the letters sit close together,
// touch one another or start words. One forward pass finds where the last
// letter lands, one backward pass pulls the match tight against it; no
// backtracking, so a key press costs a few passes over each name.
function fuzzyQuality(text, q) {
  var n = q.length, m = text.length
  if (n < 2 || n > m) return 0
  var j = 0, end = -1, i
  for (i = 0; i < m; i++) {
    if (text.charCodeAt(i) === q.charCodeAt(j) && ++j === n) { end = i; break }
  }
  if (end < 0) return 0
  var pos = new Array(n)
  j = n - 1
  for (i = end; i >= 0 && j >= 0; i--) {
    if (text.charCodeAt(i) === q.charCodeAt(j)) pos[j--] = i
  }
  var bonus = 0
  for (j = 0; j < n; j++) {
    if (j > 0 && pos[j] === pos[j - 1] + 1) bonus++
    if (isWordStart(text, pos[j])) bonus++
  }
  var tight = n / (pos[n - 1] - pos[0] + 1)
  return 0.01 + 0.99 * (0.5 * tight + 0.5 * Math.min(1, bonus / (2 * n)))
}

function squash(q) { return q.replace(/\s+/g, "") }

// The fuzzy tier for a quality, or -1.
function fuzzyTier(quality) { return quality > 0 ? FUZZY + (1 - quality) : -1 }

// One app: today's tiers, then fuzzy on the name.
function scoreAppFuzzy(e, q, fuzzy) {
  var s = scoreApp(e, q)
  if (s >= 0 || !fuzzy) return s
  return fuzzyTier(fuzzyQuality(e.name.toLowerCase(), squash(q)))
}

// The name alone: what a field search adds to the field (as the fork's keys).
function scoreNameFuzzy(e, q, fuzzy) {
  var s = scoreName(e, q)
  if (s >= 0 || !fuzzy) return s
  return fuzzyTier(fuzzyQuality(e.name.toLowerCase(), squash(q)))
}

// ----------------------------------------------------------- field prefixes
// "@c game": one field of the apps is searched instead of the name. The
// letters are the fork's.
var FIELDS = {
  i: function (e) { return [e.id] },
  c: function (e) { return e.categories },
  d: function (e) { return [e.comment] },
  e: function (e) { return [e.execString] },
  w: function (e) { return [e.startupClass] },
  g: function (e) { return [e.genericName] },
  k: function (e) { return e.keywords },
  t: function (e) { return [] }
}

// { field, q } when `text` is "<prefix><letter> <query>", else null. Empty
// `prefix` is off.
function parseField(text, prefix) {
  if (!prefix) return null
  var t = String(text || "").replace(/^\s+/, "").toLowerCase()
  var p = String(prefix).toLowerCase()
  if (t.indexOf(p) !== 0 || t.length < p.length + 2) return null
  var f = t.charAt(p.length)
  if (!FIELDS[f] || t.charAt(p.length + 1) !== " ") return null
  return { field: f, q: t.slice(p.length + 2).trim() }
}

function fieldText(e, field) {
  var v = FIELDS[field](e) || []
  var out = []
  for (var i = 0; i < v.length; i++) if (v[i]) out.push(String(v[i]))
  return out.join(" ").toLowerCase()
}

// The best score of an app for a field query, or -1. The name still counts,
// as the fork's weights (0.9 field, 0.1 name) let it; an empty query lists
// the apps that have the field ("@t " is the terminal apps).
function scoreField(e, f, fuzzy) {
  if (f.field === "t") {
    if (!e.runInTerminal) return -1
    return f.q ? scoreNameFuzzy(e, f.q, fuzzy) : 3
  }
  var text = fieldText(e, f.field)
  if (!f.q) return text ? 3 : -1
  var best = text ? tier(text, f.q) : -1
  var s = scoreNameFuzzy(e, f.q, fuzzy)
  return best < 0 || (s >= 0 && s < best) ? s : best
}

// ---------------------------------------------------------------- the apps
// Entries are DesktopEntry-like objects. `o`:
//   favs    ids that come first among equals
//   usage   { id: launches } or null; only breaks ties, after favourites
//   fuzzy   letters in order are enough, below every other match
//   prefix  the field prefix, "" for none
function searchApps(apps, text, o) {
  o = o || {}
  var favs = o.favs || [], usage = o.usage || null
  var fav = {}
  for (var k = 0; k < favs.length; k++) fav[favs[k]] = true
  var q = String(text || "").trim().toLowerCase()
  var f = q ? parseField(text, o.prefix) : null

  var rows = []
  for (var i = 0; i < apps.length; i++) {
    var e = apps[i]
    var s = q ? scoreAppFuzzy(e, q, o.fuzzy) : 0
    if (f) {
      var t = scoreField(e, f, o.fuzzy)
      if (t >= 0 && (s < 0 || t < s)) s = t
    }
    if (s < 0) continue
    rows.push({ e: e, s: s, fav: fav[e.id] ? 0 : 1, use: usage ? (usage[e.id] || 0) : 0, name: e.name })
  }
  rows.sort(function (a, b) {
    return a.s - b.s || a.fav - b.fav || b.use - a.use || a.name.localeCompare(b.name)
  })
  return rows.map(function (r) { return r.e })
}

// ------------------------------------------------------- other filtered lists
// Items whose texts (`texts(item)`) contain the query, in their own order, as
// before; with `fuzzy`, the ones that only match letter by letter follow,
// the closest first.
function filterList(list, text, texts, fuzzy) {
  var q = String(text || "").trim().toLowerCase()
  if (!q) return list
  var sq = squash(q)
  var hits = [], loose = []
  for (var i = 0; i < list.length; i++) {
    var ts = texts(list[i]), hit = false, best = 0
    for (var j = 0; j < ts.length; j++) {
      var t = String(ts[j]).toLowerCase()
      if (t.indexOf(q) >= 0) { hit = true; break }
      if (fuzzy) best = Math.max(best, fuzzyQuality(t, sq))
    }
    if (hit) hits.push(list[i])
    else if (best > 0) loose.push({ item: list[i], quality: best })
  }
  if (loose.length) {
    loose.sort(function (a, b) { return b.quality - a.quality })
    for (var k = 0; k < loose.length; k++) hits.push(loose[k].item)
  }
  return hits
}

// ------------------------------------------------------------ launch counts
// services/AppUsage.qml keeps { version, counts: { id: n } } and nothing else.
var USAGE_MAX = 500

function parseUsage(text) {
  var out = {}
  try {
    var d = JSON.parse(String(text || ""))
    var c = d && typeof d === "object" && d.counts && typeof d.counts === "object" ? d.counts : {}
    for (var id in c) {
      var n = Math.floor(Number(c[id]))
      if (id && isFinite(n) && n > 0) out[id] = Math.min(n, 1000000)
    }
  } catch (e) {}
  return out
}

// A new object: one more launch of `id`. Past USAGE_MAX the least used go.
function bumpUsage(counts, id) {
  var next = {}
  for (var k in counts) next[k] = counts[k]
  next[id] = (next[id] || 0) + 1
  var ids = Object.keys(next)
  if (ids.length > USAGE_MAX) {
    ids.sort(function (a, b) { return next[b] - next[a] })
    var kept = {}
    for (var i = 0; i < USAGE_MAX; i++) kept[ids[i]] = next[ids[i]]
    kept[id] = next[id]
    return kept
  }
  return next
}

function usageJson(counts) { return JSON.stringify({ version: 1, counts: counts }, null, 2) + "\n" }

// ---------------------------------------------------------------- clipboard
function isFileEntry(entry) {
  return !!entry && entry.type === "text" && /(^|\n)\s*file:\/\/(localhost)?\//.test(String(entry.text || ""))
}

// "text", "images" or "files".
function clipKind(entry) {
  if (!entry) return "text"
  return entry.type === "image" ? "images" : isFileEntry(entry) ? "files" : "text"
}

// The history cut down to one kind before the engine caps its rows, with
// `map`: where each kept entry sat in the whole history. A row's `index` is
// the one the engine counted in what it was given; `map[row.index]` is the
// one delete, paste and copy need.
function clipFiltered(history, kind) {
  var entries = [], map = []
  for (var i = 0; i < history.length; i++) {
    if (clipKind(history[i]) === kind) { entries.push(history[i]); map.push(i) }
  }
  return { entries: entries, map: map }
}

// --------------------------------------------------------- wallpaper folders
function folderOf(path) {
  var i = String(path).lastIndexOf("/")
  return i > 0 ? path.slice(0, i) : ""
}

// One tab per folder the wallpapers come from, in the order they first
// appear: { id: folder, text: label }. Omarchy's theme backgrounds are
// "Theme", the ones under ~/.config/omarchy/backgrounds "Yours"; any other
// folder takes its own name (with its parent's when two would read alike).
function wallFolders(walls) {
  var ids = []
  for (var i = 0; i < walls.length; i++) {
    var d = folderOf(walls[i].key)
    if (ids.indexOf(d) < 0) ids.push(d)
  }
  var names = ids.map(function (d) {
    if (/\/omarchy\/backgrounds\/[^\/]+$/.test(d)) return "Yours"
    if (/\/current\/theme\/backgrounds$/.test(d)) return "Theme"
    return d.split("/").pop() || "/"
  })
  return ids.map(function (d, k) {
    var text = names[k]
    if (names.indexOf(text) !== names.lastIndexOf(text)) text = d.split("/").slice(-2).join("/")
    return { id: d, text: text }
  })
}

// The folder the current wallpaper is in. Omarchy's current background is a
// resolved link, so a path that is none of the keys is found by file name.
function currentFolder(walls, current) {
  if (!walls.length) return ""
  var hit = null, name = String(current || "").split("/").pop()
  for (var i = 0; i < walls.length && !hit; i++) if (walls[i].key === current) hit = walls[i]
  for (var j = 0; j < walls.length && !hit && name; j++) if (walls[j].key.split("/").pop() === name) hit = walls[j]
  return folderOf((hit || walls[0]).key)
}

// ------------------------------------------------------- clipboard preview
// The fork's guess that a text is code (its Clipboard.looksLikeCode), which
// the preview then sets in the monospace face.
function looksLikeCode(text) {
  var t = String(text || "").trim()
  if (!t) return false
  if ((t.startsWith("{") && (t.indexOf(":") >= 0 || t.indexOf("\"") >= 0)) || (t.startsWith("[") && t.indexOf("{") >= 0)) return true
  if (/^#!\/|^\s*(?:import|export|const|let|var|function|class|def|async|fn|pub|struct|enum|interface|type|SELECT|INSERT|UPDATE|DELETE|CREATE|FROM|RUN|sudo|git|pacman|paru|cmake|systemctl|hyprctl|docker|curl|ssh)\b/.test(t)) return true
  if (/^<[a-zA-Z][\w:-]*(\s|>)/.test(t)) return true
  if (/(?:=>|::|&&|\|\||->|\$\(|\{\s*\n|;\s*$)/.test(t)) return true
  if (/^(\/[\w.-]+){2,}(\s|$)/.test(t)) return true
  return false
}

// "#1e90ff" (or #rgb, #rrggbbaa) alone in the text: the colour, else "".
function colourOf(text) {
  var t = String(text || "").trim()
  return /^#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i.test(t) ? t : ""
}

// "1,204 chars · 31 lines"; the engine keeps `cap` characters of a long text,
// so from there on the counts are a floor and say so.
function textMeta(text, cap) {
  var t = String(text || "")
  var more = cap && t.length >= cap ? "+" : ""
  var lines = t.length ? t.split("\n").length : 0
  var out = t.length + more + (t.length === 1 && !more ? " char" : " chars")
  return lines > 1 ? out + " · " + lines + more + " lines" : out
}
