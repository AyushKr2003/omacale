.pragma library

// The study ledger's arithmetic, pure (node tests/test-focus.js): the fork's
// services/FocusLedger.qml. `days` is its file format, "yyyy-MM-dd" to
// { focusSecs, sessions, restDay, subjects: { name: secs } }.

var NONE = "__none__"   // time with no subject

function key(d) {
  var m = d.getMonth() + 1, n = d.getDate()
  return d.getFullYear() + "-" + (m < 10 ? "0" : "") + m + "-" + (n < 10 ? "0" : "") + n
}
// At noon, so stepping by days never trips over a clock change.
function noon(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate(), 12) }
function shifted(d, n) { var r = noon(d); r.setDate(r.getDate() + n); return r }

function secsOn(days, k) { return days[k] && days[k].focusSecs ? Math.round(days[k].focusSecs) : 0 }

// A copy with time and finished sessions added to one day, so bindings on
// the object see it change.
function added(days, k, subject, secs, sessions) {
  var out = {}
  for (var x in days) out[x] = days[x]
  var o = days[k] || {}
  var subjects = {}
  for (var s in (o.subjects || {})) subjects[s] = o.subjects[s]
  if (secs > 0) { var n = subject || NONE; subjects[n] = (subjects[n] || 0) + secs }
  out[k] = { focusSecs: (o.focusSecs || 0) + secs, sessions: (o.sessions || 0) + (sessions || 0), restDay: !!o.restDay, subjects: subjects }
  return out
}

// Days in a row over the threshold. Today counts once it is over it and
// doesn't break the run before that; a rest day neither counts nor breaks.
function streak(days, today, thresholdSecs) {
  var n = secsOn(days, key(today)) >= thresholdSecs ? 1 : 0
  for (var i = 1; i < 800; i++) {
    var k = key(shifted(today, -i))
    if (secsOn(days, k) >= thresholdSecs) n++
    else if (!(days[k] && days[k].restDay)) break
  }
  return n
}

function clock(secs) {
  var v = Math.max(0, Math.round(secs)), h = Math.floor(v / 3600), m = Math.floor(v % 3600 / 60), s = v % 60
  var two = function(x) { return (x < 10 ? "0" : "") + x }
  return (h > 0 ? h + ":" : "") + two(m) + ":" + two(s)
}
function human(secs) {
  if (!(secs > 0)) return "0m"
  if (secs < 60) return Math.round(secs) + "s"
  var t = Math.floor(secs / 60), h = Math.floor(t / 60), m = t % 60
  return h > 0 ? h + "h " + (m < 10 ? "0" : "") + m + "m" : m + "m"
}

// "Maths, physics ,, maths" -> ["Maths", "physics"]
function subjects(text) {
  var out = [], seen = {}
  String(text || "").split(",").forEach(function(s) {
    var t = s.trim(), l = t.toLowerCase()
    if (t && t !== NONE && !seen[l]) { seen[l] = true; out.push(t) }
  })
  return out
}

// The next break: the long one once enough sessions have been finished.
function nextBreak(cycles, before) { return cycles >= before ? "longBreak" : "shortBreak" }

// A saved timer, checked before it is trusted; null when it is no use: an
// older day's, more than 12 hours old, or not one of ours. One that was
// running comes back paused if it was saved over two minutes ago.
function restored(raw, now) {
  var s
  try { s = JSON.parse(raw) } catch (e) { return null }
  if (!s || typeof s !== "object" || s.version !== 1 || !s.sessionActive) return null
  var int = function(v, hi) { return typeof v === "number" && isFinite(v) ? Math.max(0, Math.min(hi, Math.round(v))) : 0 }
  var saved = typeof s.savedAt === "number" && isFinite(s.savedAt) ? s.savedAt : 0
  var age = now.getTime() - saved
  if (saved <= 0 || age < -60000 || age > 12 * 3600000 || key(new Date(saved)) !== key(now)) return null
  if (["focus", "shortBreak", "longBreak"].indexOf(s.phase) < 0 || ["timer", "stopwatch"].indexOf(s.mode) < 0) return null
  var remaining = int(s.remaining, 36000)
  return {
    mode: s.mode, phase: s.phase, remaining: remaining, elapsed: int(s.elapsed, 86400),
    phaseTotal: Math.max(remaining, int(s.phaseTotal, 36000)), phaseTickSecs: int(s.phaseTickSecs, 86400),
    cycleCount: int(s.cycleCount, 100), subject: typeof s.subject === "string" ? s.subject : "",
    running: !!s.running && age <= 120000
  }
}
// Do not disturb was turned on by the timer and never given back.
function heldDnd(raw) {
  try { return JSON.parse(raw).dndEngaged === true } catch (e) { return false }
}
