.pragma library

// Notes and to-dos without any QML in them (node tests/test-notes.js): the
// fork's services/NotesStore.qml rules and its MarkdownNoteView parser.

function day(d) {
  var m = d.getMonth() + 1, n = d.getDate()
  return d.getFullYear() + "-" + (m < 10 ? "0" : "") + m + "-" + (n < 10 ? "0" : "") + n
}
function dayAfter(d, n) { return day(new Date(d.getFullYear(), d.getMonth(), d.getDate() + n, 12)) }
function copy(o, changes) {
  var out = {}
  for (var k in o) out[k] = o[k]
  for (var c in changes) out[c] = changes[c]
  return out
}

// ---------------------------------------------------------------- file
// null when the text isn't a notes file, so that it is never written over.
function load(raw) {
  var d = {}
  if (String(raw || "").trim() !== "") {
    try { d = JSON.parse(raw) } catch (e) { return null }
    if (!d || typeof d !== "object" || Array.isArray(d)) return null
  }
  var items = function(a) { return Array.isArray(a) ? a.filter(function(x) { return x && typeof x === "object" && typeof x.id === "string" && x.id !== "" }) : [] }
  var s = d.settings && typeof d.settings === "object" ? d.settings : {}
  return {
    notes: items(d.notes).filter(function(n) { return !blank(n) }), todos: items(d.todos), trashTodos: items(d.trashTodos),
    viewMode: s.viewMode === "list" ? "list" : "grid", todoSortMode: s.todoSortMode === "date" ? "date" : "latest", rest: d
  }
}
function blank(n) { return String(n.title || "").trim() === "" && String(n.body || "").trim() === "" }

// --------------------------------------------------------------- to-dos
// "yyyy-MM-dd" as { label, status, days }; null without a due date.
function due(text, now) {
  var m = /^(\d{4})-(\d{1,2})-(\d{1,2})$/.exec(String(text || "").trim())
  if (!m) return null
  var days = Math.round((new Date(+m[1], +m[2] - 1, +m[3], 12) - new Date(now.getFullYear(), now.getMonth(), now.getDate(), 12)) / 86400000)
  return days < 0 ? { label: "Overdue", status: "overdue", days: days } : days === 0 ? { label: "Today", status: "today", days: 0 }
    : days === 1 ? { label: "Tomorrow", status: "tomorrow", days: 1 } : { label: "in " + days + " days", status: "upcoming", days: days }
}
// Newest first; by date, overdue ones share the top and undated ones go last.
function sorted(todos, mode, now) {
  var rank = function(t) { var d = due(t.due, now); return d ? Math.max(-1, d.days) : 1e6 }
  return todos.filter(function(t) { return !t.done }).sort(function(a, b) {
    return (mode === "date" ? rank(a) - rank(b) : 0) || (b.createdAt || 0) - (a.createdAt || 0)
  })
}
// A habit's streak grows when it was also done yesterday, and starts again
// otherwise; ticking it twice in a day counts once.
function completed(t, now) {
  if (t.done) return t
  var today = day(now)
  if (!t.repeating || t.lastCompletedDate === today) return copy(t, { done: true })
  return copy(t, { done: true, lastCompletedDate: today, streak: t.lastCompletedDate === dayAfter(now, -1) ? (t.streak || 0) + 1 : 1 })
}
// Habits come back the day after they were done, and a missed day ends the
// streak. The same array when nothing has changed.
function rolled(todos, now) {
  var today = day(now), yesterday = dayAfter(now, -1), changed = false
  var out = todos.map(function(t) {
    if (!t.repeating) return t
    var c = {}
    if (t.done && t.lastCompletedDate !== today) c.done = false
    if ((t.streak || 0) > 0 && t.lastCompletedDate && t.lastCompletedDate < yesterday) c.streak = 0
    if (c.done === undefined && c.streak === undefined) return t
    changed = true
    return copy(t, c)
  })
  return changed ? out : todos
}
function resetsIn(now) {
  var mins = Math.floor((new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1) - now) / 60000)
  return mins >= 60 ? "Resets in " + Math.floor(mins / 60) + "h" : "Resets in " + Math.max(1, mins) + "m"
}

// --------------------------------------------------------------- shapes
var TASKS = ["cookie4", "cookie6", "cookie9", "cookie12", "clover4", "sunny", "verySunny", "softBurst", "ghostish", "gem", "pentagon", "diamond", "oval", "pill", "slanted"]
var BULLETS = ["circle", "cookie4", "cookie6", "cookie7", "cookie9", "cookie12", "softBurst", "sunny", "verySunny", "pentagon", "gem", "arch", "fan", "oval", "ghostish", "slanted", "triangle", "diamond", "clamShell"]
function hash(s) {
  var h = 0
  for (var i = 0; i < s.length; i++) h = ((h << 5) - h + s.charCodeAt(i)) | 0
  h ^= h >>> 16; h = Math.imul(h, 0x85ebca6b); h ^= h >>> 13; h = Math.imul(h, 0xc2b2ae35); h ^= h >>> 16
  return h >>> 0
}
function taskShape(t) {
  if (!t) return TASKS[0]
  return TASKS[(typeof t.shapeIndex === "number" ? Math.abs(Math.floor(t.shapeIndex)) : hash(String(t.id))) % TASKS.length]
}

// ------------------------------------------------------------- Markdown
// A card's preview: the text without its markup.
function snippet(body) {
  return String(body || "").replace(/^#+\s+/gm, "").replace(/^[*\-+]\s+/gm, "• ").replace(/^\d+[.)]\s+/gm, "")
    .replace(/\*\*([^*]+)\*\*/g, "$1").replace(/\*([^*]+)\*/g, "$1").replace(/~~([^~]+)~~/g, "$1")
    .replace(/`([^`]+)`/g, "$1").replace(/\[([^\]]+)\]\([^)]+\)/g, "$1").trim()
}
// For Text.MarkdownText, which also takes HTML and fetches the images either
// names: a zero-width space after every "<" and "!" before "[" leaves both as
// text, inside code spans too.
// Text ignores linkColor there and draws links blue, so with a `colour` the
// plain ones are written as anchors: no markup of any kind in the label or the
// address, so that nothing of a note's can end up inside a tag.
function inline(text, colour) {
  var src = String(text || "").replace(/</g, "<\u200b").replace(/!(?=\[)/g, "!\u200b")
  if (!colour) return src
  return src.replace(/(`+)[^`]*\1|\\\[|\[([^\[\]<>&`*_~"'\\]+)\]\((https?:\/\/[^\s<>"'`()\\]+|mailto:[^\s<>"'`()\\]+)\)|(^|\s)(https?:\/\/[^\s<>&"'`()\[\]*_~\\]+)/g,
    function(all, tick, label, url, gap, bare) {
      if (!url && !bare) return all
      // Its own address as a label would be made a link again.
      return (gap || "") + "<a href=\"" + (url || bare).replace(/&/g, "&amp;") + "\" style=\"color:" + colour + "\">"
        + (label || bare).replace(/:\/\//g, ":\u200b//").replace(/www\./g, "www\u200b.") + "</a>"
    })
}

function cells(row) {
  return row.trim().replace(/^\|/, "").replace(/([^\\])\|$/, "$1").replace(/\\\|/g, "\ue000").split("|")
    .map(function(c) { return c.replace(/\ue000/g, "|").trim() })
}
function isDelimiter(row) {
  return !!row && row.indexOf("|") >= 0 && cells(row).every(function(c) { return /^:?-+:?$/.test(c) })
}
// The note's lines as blocks, each with where its text ends in the source
// (`end`), for putting the cursor where a double click was.
function blocks(text) {
  var lines = String(text || "").split("\n"), out = [], at = 0
  if (String(text || "").trim() === "") return out
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i], t = line.trim(), start = at, end = at + line.length, m
    at = end + 1
    if (t.indexOf("```") === 0) {
      var code = []
      while (++i < lines.length) {
        at += lines[i].length + 1
        if (lines[i].trim().indexOf("```") === 0) break
        code.push(lines[i])
      }
      out.push({ type: "code", text: code.join("\n"), start: start, end: Math.min(at - 1, String(text).length), codeStart: end + 1 })
    } else if (t === "") out.push({ type: "space", text: "", end: end })
    else if ((m = /^(#{1,3})\s+(.*)$/.exec(t))) out.push({ type: "h" + m[1].length, text: m[2], end: end })
    else if (/^(---+|\*\*\*+|___+|- - -|\* \* \*)$/.test(t)) out.push({ type: "rule", text: "", end: end })
    else if ((m = /^(\d+)[.)]\s+(.*)$/.exec(t))) out.push({ type: "number", number: m[1], text: m[2], shape: bullet(m[2]), end: end })
    else if ((m = /^[*\-+]\s+(.*)$/.exec(t))) out.push({ type: "bullet", text: m[1], shape: bullet(m[1]), end: end })
    else if ((m = /^>\s?(.*)$/.exec(t))) out.push({ type: "quote", text: m[1], end: end })
    else if (line.indexOf("|") >= 0 && isDelimiter(lines[i + 1])) {
      var head = cells(line), rows = [], ends = [end]
      var align = cells(lines[i + 1]).map(function(c) { return /^:.*:$/.test(c) ? "center" : /:$/.test(c) ? "right" : "left" })
      at += lines[++i].length + 1
      while (i + 1 < lines.length && lines[i + 1].trim() !== "" && lines[i + 1].indexOf("|") >= 0) {
        var row = cells(lines[++i])
        rows.push(head.map(function(_, c) { return row[c] === undefined ? "" : row[c] }))
        ends.push(at + lines[i].length)
        at += lines[i].length + 1
      }
      var widths = head.map(function(h, c) {
        return Math.max(110, Math.min(420, rows.reduce(function(w, r) { return Math.max(w, r[c].length) }, h.length) * 9 + 36))
      })
      out.push({ type: "table", text: "", head: head, rows: rows, align: head.map(function(_, c) { return align[c] || "left" }), widths: widths, ends: ends, end: ends[ends.length - 1] })
    } else out.push({ type: "text", text: line, end: end })
  }
  return out
}
function bullet(text) { return BULLETS[hash(text.trim().toLowerCase()) % BULLETS.length] }
// Where in the note a double click `part` (0 to 1) of the way down a block is.
function cursorIn(b, part) {
  if (b.type === "table") return b.ends[Math.max(0, Math.min(b.ends.length - 1, Math.floor(part * b.ends.length)))]
  if (b.type !== "code") return b.end
  var ls = b.text.split("\n"), n = Math.max(0, Math.min(ls.length - 1, Math.floor(part * ls.length)))
  return Math.min(b.end, b.codeStart + ls.slice(0, n + 1).join("\n").length)
}
