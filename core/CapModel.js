.pragma library

// The moving snow on a bar pill (components/SnowCap.qml). The cap is a height
// field: how full each column over the pill's top is (1 is the settled cap
// WinterModel draws). A jolt sheds some off the nearer shoulder, the rest
// slumps to its angle of repose, and it slowly fills again. Pure and seeded;
// tested by tests/test-cap.js. Snow is conserved: mass() never changes.

var CELLS = 16
var KEEP = 0.45          // of the whole cap, however often it is jolted
var FLOOR = 0.2          // of any one column
var REPOSE = 0.08        // fill difference neighbours hold before sliding
var SETTLE = 2           // s: motion never lasts longer
var COOLDOWN = 0.5       // s between sheds
var REFILL = 180         // s an empty column would take to grow back
var GRAVITY = 240        // px/s^2 at 1x, down the screen
var MAX_DT = 0.1

function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

// How much snow a full column holds: thinner towards the shoulders.
var DEPTH = []
for (var i = 0; i < CELLS; i++) DEPTH.push(Math.sqrt(Math.sin(Math.PI * (i + 0.5) / CELLS)))
var TOTAL = DEPTH.reduce(function (a, b) { return a + b }, 0)

function random(s) {
  s.rng = (s.rng + 0x6D2B79F5) >>> 0
  var r = Math.imul(s.rng ^ (s.rng >>> 15), 1 | s.rng)
  r ^= r + Math.imul(r ^ (r >>> 7), 61 | r)
  return ((r ^ (r >>> 14)) >>> 0) / 4294967296
}

function create(seed) {
  var h = 2166136261, text = String(seed)
  for (var i = 0; i < text.length; i++) h = Math.imul(h ^ text.charCodeAt(i), 16777619)
  var s = { rng: h >>> 0, fill: [], parts: [], fallen: 0 }
  reset(s)
  return s
}

// The settled, full cap (also what a battery shows).
function reset(s) {
  for (var i = 0; i < CELLS; i++) s.fill[i] = 1
  s.parts = []
  s.fallen = 0
  stop(s)
}

// Ends the motion where it is.
function stop(s) {
  for (var i = 0; i < s.parts.length; i++) s.fallen += s.parts[i].mass
  s.parts = []
  s.sway = 0
  s.swayV = 0
  s.t = 0
  s.cool = 0
  s.moving = false
}

function held(s) {
  var m = 0
  for (var i = 0; i < CELLS; i++) m += s.fill[i] * DEPTH[i]
  return m
}

function mass(s) {
  var m = held(s) + s.fallen
  for (var i = 0; i < s.parts.length; i++) m += s.parts[i].mass
  return m
}

function full(s) {
  for (var i = 0; i < CELLS; i++) if (Math.abs(s.fill[i] - 1) > 0.005) return false
  return true
}

// `at` is where along the pill (0..1) it was hit. `g` is the pill's geometry in
// its own px: { left, right (the cap's ends), surface(x) (the pill's top),
// scale, bounds: {left, top, right, bottom} (the bar) }.
function jolt(s, strength, at, g) {
  var k = clamp(Number(strength) || 0, 0, 1)
  if (!k || !g || !(g.right > g.left) || !(g.scale > 0) || s.cool > 0) return false
  var u = isFinite(at) ? clamp(at, 0.1, 0.9) : 0.2 + random(s) * 0.6
  var dir = u < 0.5 ? -1 : 1
  var centre = u + dir * 0.12

  s.swayV = clamp(s.swayV + dir * k * 16, -20, 20)
  s.moving = true
  s.t = 0
  s.cool = COOLDOWN

  var weights = [], sum = 0, i
  for (i = 0; i < CELLS; i++) {
    var d = ((i + 0.5) / CELLS - centre) / 0.22
    var w = Math.exp(-d * d) * Math.max(0, s.fill[i] - FLOOR) * DEPTH[i]
    weights.push(w)
    sum += w
  }
  var want = Math.min(k * (0.15 + random(s) * 0.08) * TOTAL, held(s) - KEEP * TOTAL)
  if (want <= 0.01 || sum <= 0) return true
  var taken = 0
  for (i = 0; i < CELLS; i++) {
    var take = Math.min(want * weights[i] / sum, Math.max(0, s.fill[i] - FLOOR) * DEPTH[i])
    s.fill[i] -= take / DEPTH[i]
    taken += take
  }

  var clumps = Math.round(3 + k * 4 + random(s)), n = Math.min(clumps, 8) + 5
  var span = g.right - g.left, px = g.scale
  var from = g.left + span * u, edge = dir < 0 ? g.left : g.right
  for (i = 0; i < n; i++) {
    var clump = i < n - 5
    var x = from + (edge - from) * (0.5 + random(s) * 0.5)
    s.parts.push({
      x: x, y: g.surface(x) + random(s) * 2 * px,
      vx: dir * (8 + random(s) * 26) * px, vy: (random(s) * 14 - 4) * px,
      r: (clump ? 1.3 + random(s) * 1.1 : 0.55 + random(s) * 0.4) * px,
      vt: (clump ? 80 + random(s) * 50 : 25 + random(s) * 25) * px,
      age: 0, life: 0.7 + random(s) * 0.45, size: 1, alpha: 1,
      angle: random(s) * 90, spin: dir * (60 + random(s) * 220),
      mass: taken / n
    })
  }
  return true
}

// Snow slides where a column stands too far above its neighbour.
function slump(s, dt) {
  var rate = 1 - Math.exp(-5 * dt), moved = false
  for (var i = 0; i < CELLS - 1; i++) {
    var diff = s.fill[i] - s.fill[i + 1]
    var excess = Math.abs(diff) - REPOSE
    if (excess <= 0.002) continue
    var from = diff > 0 ? i : i + 1, to = diff > 0 ? i + 1 : i
    var m = excess * rate / (1 / DEPTH[from] + 1 / DEPTH[to])
    s.fill[from] -= m / DEPTH[from]
    s.fill[to] += m / DEPTH[to]
    moved = true
  }
  return moved
}

// Moves it on by dt seconds; false once it has come to rest.
function advance(s, dt, g) {
  if (!s.moving) return false
  dt = clamp(Number(dt) || 0, 0, MAX_DT)
  if (!dt) return true
  var steps = Math.ceil(dt * 60 - 1e-6), h = dt / steps, slid = false
  var px = g && g.scale > 0 ? g.scale : 1, b = g && g.bounds
  for (var n = 0; n < steps; n++) {
    s.t += h
    s.cool = Math.max(0, s.cool - h)
    slid = slump(s, h)
    // The icicles: a damped spring, a pixel at most.
    s.swayV += (-300 * s.sway - 12 * s.swayV) * h
    s.sway = clamp(s.sway + s.swayV * h, -1, 1)
    for (var i = s.parts.length - 1; i >= 0; i--) {
      var p = s.parts[i]
      p.age += h
      // Air drag: each closes on its own terminal speed.
      var tau = p.vt / (GRAVITY * px)
      p.vy += (p.vt - p.vy) * (1 - Math.exp(-h / tau))
      p.vx *= Math.exp(-h / (tau * 1.4))
      p.x += p.vx * h
      p.y += p.vy * h
      if (b) {
        p.x = clamp(p.x, b.left + p.r, Math.max(b.left + p.r, b.right - p.r))
        p.y = clamp(p.y, b.top + p.r, Math.max(b.top + p.r, b.bottom - p.r))
        if (p.y >= b.bottom - p.r) p.age += h * 3
      }
      p.angle = (p.angle + p.spin * h) % 360
      var left = Math.max(0, 1 - p.age / p.life)
      p.size = 0.45 + 0.55 * left
      p.alpha = Math.min(1, left * 2)
      if (!left) {
        s.fallen += p.mass
        s.parts.splice(i, 1)
      }
    }
  }
  var still = !slid && !s.parts.length && Math.abs(s.sway) < 0.02 && Math.abs(s.swayV) < 0.3
  if (still || s.t >= SETTLE) stop(s)
  return s.moving
}

// Fresh snow, a little at a time; true if the cap changed.
function regrow(s, dt) {
  dt = Math.max(0, Number(dt) || 0)
  if (!dt || s.moving || full(s)) return false
  var step = dt / REFILL
  for (var i = 0; i < CELLS; i++) {
    var d = clamp(1 - s.fill[i], -step, step)
    s.fill[i] += d
    s.fallen -= d * DEPTH[i]
  }
  if (full(s)) reset(s)
  return true
}
