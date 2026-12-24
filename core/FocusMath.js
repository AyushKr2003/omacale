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

// ------------------------------------------------ the dashboard's Focus tab
function own(days, k) { return Object.prototype.hasOwnProperty.call(days, k) ? days[k] : null }
function dayKeys(days) { return Object.keys(days).filter(function(k) { return /^\d{4}-\d{2}-\d{2}$/.test(k) && days[k] && typeof days[k] === "object" }).sort() }
function fromKey(k) { var p = k.split("-"); return new Date(+p[0], +p[1] - 1, +p[2], 12) }
// The week's days, Monday first.
function weekKeys(today) {
  var out = [], back = (today.getDay() + 6) % 7
  for (var i = 0; i < 7; i++) out.push(key(shifted(today, i - back)))
  return out
}
// What the breakdown can be stepped through: 0 this week, 1 today, 2 to 7 the
// six days before, 8 everything.
var ALL = 8
function scopeKeys(days, scope, today) {
  return scope >= ALL ? dayKeys(days) : scope <= 0 ? weekKeys(today) : [key(shifted(today, 1 - scope))]
}
function totals(days, keys) {
  var t = { secs: 0, sessions: 0, active: 0 }
  keys.forEach(function(k) {
    var s = secsOn(days, k), o = own(days, k)
    t.secs += s
    t.sessions += o && o.sessions > 0 ? Math.round(o.sessions) : 0
    if (s > 0) t.active++
  })
  return t
}
// [{ name, secs }] of the subjects (or, by `field`, the apps), most first.
function breakdown(days, keys, n, field) {
  var sum = {}
  keys.forEach(function(k) {
    var o = own(days, k), m = o ? o[field || "subjects"] : null
    for (var s in (m || {})) if (m[s] > 0) sum["=" + s] = (sum["=" + s] || 0) + m[s]
  })
  return Object.keys(sum).map(function(s) { return { name: s.slice(1), secs: Math.round(sum[s]) } })
    .filter(function(x) { return x.secs > 0 }).sort(function(a, b) { return b.secs - a.secs || (a.name < b.name ? -1 : 1) }).slice(0, n)
}
// One subject's time in those days given to another.
function moved(days, keys, from, to) {
  var out = {}
  for (var x in days) out[x] = days[x]
  if (from === to) return out
  keys.forEach(function(k) {
    var o = own(days, k)
    if (!o || !o.subjects || !(o.subjects[from] > 0)) return
    var c = {}, s = {}
    for (var f in o) c[f] = o[f]
    for (var n in o.subjects) if (n !== from) s[n] = o.subjects[n]
    s[to] = (s[to] || 0) + o.subjects[from]
    c.subjects = s
    out[k] = c
  })
  return out
}
function rested(days, k, on) {
  var out = added(days, k, "", 0, 0)
  out[k].restDay = !!on
  return out
}
function dayState(days, k, today, thresholdSecs) {
  var t = key(today), o = own(days, k)
  return k > t ? "future" : secsOn(days, k) >= thresholdSecs ? "done" : o && o.restDay ? "rest" : k === t ? "today" : "missed"
}
function bestStreak(days, today, thresholdSecs) {
  var keys = dayKeys(days), best = 0, run = 0, t = key(today)
  if (!keys.length) return 0
  var d = fromKey(keys[0])
  for (var i = 0, k = key(d); i < 3650 && k <= t; i++, k = key(d = shifted(d, 1))) {
    var o = own(days, k)
    if (secsOn(days, k) >= thresholdSecs) best = Math.max(best, ++run)
    else if (!(o && o.restDay) && k !== t) run = 0
  }
  return best
}
// `n` weeks up to this one. A week that begins a month has its number (0 to
// 11) in `month`, others -1; `level` is 0 to 4 against the day's goal.
function heatmap(days, today, n, thresholdSecs, goalSecs) {
  var goal = Math.max(thresholdSecs, goalSecs), t = key(today), weeks = [], last = -1
  var monday = shifted(today, -((today.getDay() + 6) % 7) - (n - 1) * 7)
  for (var w = 0; w < n; w++) {
    var week = { month: -1, days: [] }
    for (var i = 0; i < 7; i++) {
      var d = shifted(monday, w * 7 + i), k = key(d), s = secsOn(days, k), o = own(days, k)
      if (d.getMonth() !== last && (w + i === 0 || i === 0 || d.getDate() === 1)) { week.month = last = d.getMonth() }
      week.days.push({ key: k, secs: s, sessions: o && o.sessions ? o.sessions : 0, rest: !!(o && o.restDay), future: k > t, today: k === t,
        level: k > t || s <= 0 ? 0 : s >= goal ? 4 : s >= goal / 2 ? 3 : s >= thresholdSecs ? 2 : 1 })
    }
    weeks.push(week)
  }
  return weeks
}

// Countdowns: { id, title, date }. Soonest first, those gone by last.
function countdowns(list) {
  return (Array.isArray(list) ? list : []).filter(function(c) {
    return c && typeof c.id === "string" && typeof c.title === "string" && /^\d{4}-\d{2}-\d{2}$/.test(c.date)
  })
}
function daysUntil(date, today) { return Math.round((fromKey(date) - noon(today)) / 86400000) }
function byDate(list, today) {
  return list.slice().sort(function(a, b) {
    var x = daysUntil(a.date, today), y = daysUntil(b.date, today)
    return (x < 0) !== (y < 0) ? (x < 0 ? 1 : -1) : x < 0 ? y - x : x - y
  })
}

// Screen time: "yyyy-MM-dd" to { totalSecs, apps: { class: secs } }.
function used(days, k, app, secs) {
  var out = {}, apps = {}, o = own(days, k) || {}
  for (var x in days) out[x] = days[x]
  for (var a in (o.apps || {})) apps[a] = o.apps[a]
  apps[app] = (Object.prototype.hasOwnProperty.call(apps, app) ? apps[app] : 0) + secs
  out[k] = { totalSecs: (o.totalSecs || 0) + secs, apps: apps }
  return out
}
function pruned(days, today, keep) {
  var first = key(shifted(today, -keep)), out = {}
  dayKeys(days).forEach(function(k) { if (k >= first) out[k] = days[k] })
  return out
}
function appSecs(days, k) { var o = own(days, k); return o && o.totalSecs > 0 ? Math.round(o.totalSecs) : 0 }
function appCount(days, k) { var o = own(days, k); return o && o.apps ? Object.keys(o.apps).length : 0 }
