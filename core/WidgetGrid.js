.pragma library

// The desktop widgets' sizes, automatic places and magnetic edges: the pure
// parts of the fork's utils/widgetgrid.js, WidgetMetrics.qml and
// WidgetWrapper.qml. A size is "<rows>x<columns>" of cells. Tested by
// tests/test-widgets.js.

var CELL = 164, GAP = 12
var MIN_SCALE = 0.7, MAX_SCALE = 1.6
var SHAPES = ["rounded", "cookie9", "cookie12", "cookie7", "cookie6", "cookie4", "sunny", "verySunny", "softBurst", "circle",
  "pill", "square", "gem", "pentagon", "clover4", "ghostish", "arch", "clamShell"]
var TYPES = {
  weather: { label: "Weather", icon: "partly_cloudy_day", size: "1x1", sizes: ["1x1", "1x2", "2x2", "1x3"], shape: "cookie6" },
  timers: { label: "Focus timer", icon: "timer", size: "1x1", sizes: ["1x1", "1x2", "2x2"], shape: "circle" },
  calendar: { label: "Calendar", icon: "calendar_month", size: "1x1", sizes: ["1x1", "1x2", "2x2"], shape: "cookie9" },
  battery: { label: "Battery", icon: "battery_charging_full", size: "1x1", sizes: ["1x1", "1x2", "2x2"], shape: "pill" },
  countdown: { label: "Countdown", icon: "hourglass_top", size: "1x1", sizes: ["1x1", "1x2", "2x2"], shape: "cookie9" },
  resources: { label: "Resources", icon: "memory", size: "2x1", sizes: ["2x1", "1x1", "1x2", "2x2", "1x3"], shape: "sunny" },
  media: { label: "Media", icon: "music_note", size: "1x2", sizes: ["1x2", "1x1", "2x2", "1x3"], shape: "cookie12" },
  todo: { label: "To-dos", icon: "checklist", size: "2x1", sizes: ["2x1", "1x1", "1x2", "2x2"], shape: "cookie7" },
  notes: { label: "Notes", icon: "sticky_note_2", size: "2x1", sizes: ["2x1", "1x1", "1x2", "2x2"], shape: "cookie4" },
  usercard: { label: "User card", icon: "person", size: "1x2", sizes: ["1x2", "1x1", "2x2"], shape: "cookie9" },
  atAGlance: { label: "At a glance", icon: "view_agenda", size: "1x2", sizes: ["1x2", "2x2", "1x3"], shape: "rounded", plain: true },
  weatherPill: { label: "Weather pill", icon: "sunny", size: "1x1", sizes: ["1x1", "1x2"], shape: "rounded", plain: true, height: 64 }
}

function clamp(v, lo, hi) { return Math.max(lo, Math.min(Math.max(lo, hi), v)) }
// The fork's config calls the timers "pomodoro".
function typeOf(e) { var t = String((e && (e.type || e.id)) || ""); return t === "pomodoro" ? "timers" : t }
function known(e) { return !!e && TYPES.hasOwnProperty(typeOf(e)) }
function rows(size) { return clamp(parseInt(String(size).split("x")[0]) || 1, 1, 2) }
function cols(size) { return clamp(parseInt(String(size).split("x")[1]) || 1, 1, 3) }
function span(n) { return CELL * n + GAP * (n - 1) }
function sizeOf(e) {
  var t = TYPES[typeOf(e)]
  if (!t) return "1x1"
  return t.sizes.indexOf(e.sizeMode) >= 0 ? e.sizeMode : t.size
}
function heightOf(e) {
  var t = TYPES[typeOf(e)]
  return t && t.height ? t.height : span(rows(sizeOf(e)))
}
// To the nearest 5%, and to 1 when close to it.
function itemScale(v) {
  v = clamp(Number(v) || 1, MIN_SCALE, MAX_SCALE)
  return Math.abs(v - 1) <= 0.045 ? 1 : Math.round(v * 20) / 20
}
function scaleOf(e) { return itemScale(e && e.options ? e.options.scale : 1) }
// Only the one-cell tiles are shaped, unless the type stays plain.
function shapeOf(e) {
  var t = TYPES[typeOf(e)]
  if (!t || t.plain || sizeOf(e) !== "1x1") return "rounded"
  var s = e.options ? e.options.outerShape : ""
  return SHAPES.indexOf(s) >= 0 ? s : t.shape
}
function placed(e) { return Number(e.x) >= 0 && Number(e.y) >= 0 }

// Where everything goes, by id: { x, y }. A widget that was dragged keeps
// its place, the rest fill the free cells from `corner`. `unit` is one
// design pixel, `area` { left, top, right, bottom }.
function place(entries, area, columns, corner, unit) {
  var step = (CELL + GAP) * unit
  var nc = Math.max(1, Math.floor((area.right - area.left + GAP * unit) / step))
  var nr = Math.max(1, Math.floor((area.bottom - area.top + GAP * unit) / step))
  var right = /right$/.test(corner), bottom = /^bottom/.test(corner)
  // The cells sit against the corner; what is left over is on the far side.
  var ox = right ? area.right + GAP * unit - nc * step : area.left, oy = bottom ? area.bottom + GAP * unit - nr * step : area.top
  var taken = [], out = {}
  function hits(b) {
    return taken.some(function (o) { return b.c < o.c + o.w && b.c + b.w > o.c && b.r < o.r + o.h && b.r + b.h > o.r })
  }
  var on = entries.filter(function (e) { return known(e) && e.enabled !== false })
  on.forEach(function (e) {
    if (!placed(e)) return
    // Every cell it touches, wherever it was dropped.
    var z = scaleOf(e), c = (e.x - ox) / step, r = (e.y - oy) / step
    var w = span(cols(sizeOf(e))) * z / (CELL + GAP), h = heightOf(e) * z / (CELL + GAP)
    taken.push({ c: c, r: r, w: w, h: h })
    out[e.id] = { x: e.x, y: e.y }
  })
  on.forEach(function (e) {
    if (out[e.id]) return
    var z = scaleOf(e)
    var w = Math.min(nc, Math.ceil(cols(sizeOf(e)) * z - 0.08)), h = Math.min(nr, Math.max(1, Math.ceil(heightOf(e) * z / (CELL + GAP) - 0.08)))
    var spot = null
    // Within the wanted columns first, then anywhere.
    ;[Math.max(w, Math.min(nc, columns || 2)), nc].some(function (limit) {
      for (var i = 0; i + h <= nr; i++) for (var j = 0; j + w <= limit; j++) {
        var b = { c: right ? nc - w - j : j, r: bottom ? nr - h - i : i, w: w, h: h }
        if (!hits(b)) { spot = b; return true }
      }
      return false
    })
    if (!spot) spot = { c: right ? nc - w : 0, r: bottom ? nr - h : 0, w: w, h: h }
    taken.push(spot)
    // Against the corner's own edges.
    var pw = span(cols(sizeOf(e))) * z * unit, ph = heightOf(e) * z * unit
    out[e.id] = {
      x: Math.round(right ? area.right - (nc - spot.c - spot.w) * step - pw : area.left + spot.c * step),
      y: Math.round(bottom ? area.bottom - (nr - spot.r - spot.h) * step - ph : area.top + spot.r * step)
    }
  })
  return out
}

// One axis of the magnet: the best of the targets within `tol`.
function pull(pos, len, lo, hi, others, gap, tol) {
  var best = { d: tol + 0.001, pos: pos, line: null }
  function to(p, line) { var d = Math.abs(p - pos); if (d < best.d) best = { d: d, pos: p, line: line } }
  to((lo + hi - len) / 2, (lo + hi) / 2)
  to(lo, lo)
  to(hi - len, hi)
  others.forEach(function (o) {
    to(o.pos, o.pos)
    to(o.pos + o.len - len, o.pos + o.len)
    to(o.pos + (o.len - len) / 2, o.pos + o.len / 2)
    if (o.beside) { to(o.pos + o.len + gap, o.pos + o.len + gap / 2); to(o.pos - gap - len, o.pos - gap / 2) }
  })
  return best
}
// A dragged card `r` { x, y, w, h } among `others`: { x, y, vline, hline },
// the lines being where it caught (null: nowhere).
function snap(r, others, area, gap, tol) {
  var x = clamp(r.x, area.left, area.right - r.w), y = clamp(r.y, area.top, area.bottom - r.h)
  var px = pull(x, r.w, area.left, area.right, others.map(function (o) {
    return { pos: o.x, len: o.w, beside: y < o.y + o.h + gap && y + r.h > o.y - gap }
  }), gap, tol)
  var py = pull(y, r.h, area.top, area.bottom, others.map(function (o) {
    return { pos: o.y, len: o.h, beside: x < o.x + o.w + gap && x + r.w > o.x - gap }
  }), gap, tol)
  return { x: Math.round(clamp(px.pos, area.left, area.right - r.w)), y: Math.round(clamp(py.pos, area.top, area.bottom - r.h)), vline: px.line, hline: py.line }
}

// A copy of the entries with one changed. `options` are merged; one set to
// null goes.
function patched(entries, id, patch) {
  return entries.map(function (e) {
    if (e.id !== id) return e
    var n = Object.assign({}, e, patch)
    if (patch.options) {
      n.options = Object.assign({}, e.options, patch.options)
      for (var k in n.options) if (n.options[k] === null) delete n.options[k]
    }
    return n
  })
}
function toggled(entries, type, on) {
  var e = entries.filter(function (x) { return typeOf(x) === type })[0]
  if (e) return patched(entries, e.id, { enabled: on })
  return on ? entries.concat([{ id: type, enabled: true }]) : entries
}
// Six weeks from the Monday on or before the 1st.
function month(year, m, today) {
  var first = new Date(year, m, 1), out = []
  for (var i = 0; i < 42; i++) {
    var d = new Date(year, m, 1 - (first.getDay() + 6) % 7 + i)
    out.push({ day: d.getDate(), inMonth: d.getMonth() === first.getMonth(), weekend: i % 7 > 4, today: d.toDateString() === today.toDateString() })
  }
  return out
}
