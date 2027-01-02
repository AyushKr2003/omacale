.pragma library

// The launcher's emoji picker, as plain functions so tests/test-emoji.js runs
// them under node. The list is Omarchy's own emojis.json ({ e, k } rows in
// Unicode's order); it has no categories, so each one starts at the first
// emoji Unicode puts in it. A start that is missing leaves its emojis in the
// category before.
var STARTS = { "😀": "smileys", "👋": "people", "🐵": "nature", "🍇": "food", "🌍": "travel", "🎃": "activities", "👓": "objects", "🏧": "symbols", "🏁": "flags" }
var CATEGORIES = [
  { id: "recent", text: "Recent" }, { id: "favourites", text: "Favourites" }, { id: "all", text: "All" },
  { id: "smileys", text: "Smileys" }, { id: "people", text: "People" }, { id: "nature", text: "Nature" },
  { id: "food", text: "Food" }, { id: "travel", text: "Travel" }, { id: "activities", text: "Activities" },
  { id: "objects", text: "Objects" }, { id: "symbols", text: "Symbols" }, { id: "flags", text: "Flags" }
]
var RECENT_MAX = 60

// Unicode's Emoji_Modifier_Base.
var BASES = [[0x261D, 0x261D], [0x26F9, 0x26F9], [0x270A, 0x270D], [0x1F385, 0x1F385], [0x1F3C2, 0x1F3C4], [0x1F3C7, 0x1F3C7],
  [0x1F3CA, 0x1F3CC], [0x1F442, 0x1F443], [0x1F446, 0x1F450], [0x1F466, 0x1F478], [0x1F47C, 0x1F47C], [0x1F481, 0x1F483],
  [0x1F485, 0x1F487], [0x1F4AA, 0x1F4AA], [0x1F574, 0x1F575], [0x1F57A, 0x1F57A], [0x1F590, 0x1F590], [0x1F595, 0x1F596],
  [0x1F645, 0x1F647], [0x1F64B, 0x1F64F], [0x1F6A3, 0x1F6A3], [0x1F6B4, 0x1F6B6], [0x1F6C0, 0x1F6C0], [0x1F6CC, 0x1F6CC],
  [0x1F90C, 0x1F90C], [0x1F90F, 0x1F90F], [0x1F918, 0x1F91F], [0x1F926, 0x1F926], [0x1F930, 0x1F939], [0x1F93D, 0x1F93E],
  [0x1F977, 0x1F977], [0x1F9B5, 0x1F9B6], [0x1F9B8, 0x1F9B9], [0x1F9BB, 0x1F9BB], [0x1F9CD, 0x1F9CF], [0x1F9D1, 0x1F9DD],
  [0x1FAC3, 0x1FAC5], [0x1FAF0, 0x1FAF8]]
var TONES = ["", "\u{1F3FB}", "\u{1F3FC}", "\u{1F3FD}", "\u{1F3FE}", "\u{1F3FF}"]

function points(s) { return Array.from(s).map(function (c) { return c.codePointAt(0) }) }
function isBase(cp) { return BASES.some(function (r) { return cp >= r[0] && cp <= r[1] }) }

// One person only: a pair takes two modifiers, which Unicode spells differently.
function takesTone(s) {
  var p = points(s)
  if (!p.length || !isBase(p[0])) return false
  return !p.slice(1).some(function (c) { return isBase(c) || c === 0x1F91D || c === 0x2764 || c === 0x1F48B })
}
function withTone(s, tone) {
  if (!(tone > 0 && tone < TONES.length) || !takesTone(s)) return s
  var c = Array.from(s)
  // The modifier replaces a variation selector.
  return c[0] + TONES[tone] + c.slice(c[1] === "\uFE0F" ? 2 : 1).join("")
}

function parse(raw) {
  var data
  try { data = JSON.parse(raw) } catch (e) { return [] }
  if (!Array.isArray(data)) return []
  var cat = "smileys", out = []
  for (var i = 0; i < data.length; i++) {
    var d = data[i]
    if (!d || typeof d.e !== "string" || !d.e) continue
    if (STARTS[d.e]) cat = STARTS[d.e]
    var k = String(d.k || "").replace(/_/g, " ")
    out.push({ emoji: d.e, keys: k.toLowerCase(), label: k.charAt(0).toUpperCase() + k.slice(1), cat: cat, tone: takesTone(d.e) })
  }
  return out
}

function byEmoji(items, list) {
  var at = {}
  items.forEach(function (it) { at[it.emoji] = it })
  return list.map(function (e) { return at[e] }).filter(Boolean)
}

// What the grid shows. A query searches the category, or everything while
// that is Recent, which would otherwise hide most matches. Every word has to
// match, the ones starting a word of the name first.
function rows(items, cat, query, state) {
  var q = String(query || "").trim().toLowerCase()
  var words = q ? q.split(/\s+/) : []
  var base = cat === "favourites" ? byEmoji(items, state.favourites)
    : cat === "recent" && !q ? byEmoji(items, state.recent)
    : cat === "all" || cat === "recent" ? items
    : items.filter(function (it) { return it.cat === cat })
  if (!words.length) return base
  var scored = []
  base.forEach(function (it, i) {
    var s = 0
    for (var w = 0; w < words.length; w++) {
      var at = it.keys.indexOf(words[w])
      if (at < 0) return
      s += at === 0 ? 0 : (" " + it.keys).indexOf(" " + words[w]) >= 0 ? 1 : 2
    }
    scored.push({ it: it, s: s, i: i })
  })
  // Nothing of this category: whatever else matches, rather than nothing.
  if (!scored.length && cat !== "all" && cat !== "recent") return rows(items, "all", query, state)
  scored.sort(function (a, b) { return a.s - b.s || a.i - b.i })
  return scored.map(function (x) { return x.it })
}

function strings(v) { return Array.isArray(v) ? v.filter(function (x, i) { return typeof x === "string" && x && v.indexOf(x) === i }) : [] }
function parseState(raw) {
  var d
  try { d = JSON.parse(raw) } catch (e) { d = null }
  d = d && typeof d === "object" ? d : {}
  var tone = Number.isInteger(d.tone) && d.tone >= 0 && d.tone < TONES.length ? d.tone : 0
  return { recent: strings(d.recent).slice(0, RECENT_MAX), favourites: strings(d.favourites), tone: tone }
}
function used(state, emoji) {
  return Object.assign({}, state, { recent: [emoji].concat(state.recent.filter(function (e) { return e !== emoji })).slice(0, RECENT_MAX) })
}
function toggled(state, emoji) {
  var has = state.favourites.indexOf(emoji) >= 0
  return Object.assign({}, state, { favourites: has ? state.favourites.filter(function (e) { return e !== emoji }) : [emoji].concat(state.favourites) })
}

// Where a key takes the cursor in a grid of `n` cells, `cols` wide.
function step(at, dx, dy, cols, n) {
  if (n < 1) return -1
  var to = at + dx + dy * cols
  if (dy > 0 && to >= n) to = Math.floor(at / cols) < Math.floor((n - 1) / cols) ? n - 1 : at
  if (dy < 0 && to < 0) to = at
  return Math.max(0, Math.min(n - 1, to))
}
