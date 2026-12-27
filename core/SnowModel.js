.pragma library

// Winter's snowfall (components/Snowfall.qml), pure: flakes under gravity and
// air drag in a slow gusting wind, landing on a drift that builds up and
// melting there. Positions are flake centres in px, speeds px/s, angles
// degrees. Seedable. Tested by tests/test-snow.js.

var MAX_FLAKES = 180
var FULL_AREA = 1920 * 1080
var DESIGNS = 4          // assets/snow/flake1..4.svg; design 0 is dot.svg
var MAX_DT = 0.1         // one call never simulates more than this
var SUBSTEP = 1 / 60
var EASE_DOWN = 0.8      // s to stop, once covered
var EASE_UP = 0.4        // s to get going again
var FADE = 0.7           // s for a flake added or removed to fade
var COLUMN = 24          // drift column width, in units
var GRAVITY = 110        // units/s^2; with terminal speed it sets the drag
var GUST_MAX = 65        // units/s at strength 1
var GUST_TAU = 0.31      // s; ~1.2 s to decay below 2%
var DRIFT_REPOSE = 0.22  // max drift slope (height/dx) before slumping
var DRIFT_WIND_THRESH = 22 // units/s before gusts move drift downwind
var _eddy = { x: 0, y: 0 } // reusable scratch to avoid per-flake allocations

function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }
function mix(a, b, t) { return a + (b - a) * t }

// mulberry32
function random(w) {
  w.seed = (w.seed + 0x6D2B79F5) | 0
  var t = Math.imul(w.seed ^ (w.seed >>> 15), 1 | w.seed)
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296
}
function between(w, a, b) { return mix(a, b, random(w)) }

// unit: px per design px (Tk.px(1)); sizeScale: flakes' size on top of that.
function create(opts) {
  var o = opts || {}
  var running = o.running !== false
  return {
    seed: (o.seed === undefined ? 1 : o.seed) | 0,
    unit: o.unit || 1, sizeScale: o.sizeScale || 1,
    w: 0, h: 0, amount: 0, drift: 0,
    flakes: [], columns: [], limits: [], driftDirty: false,
    t: 0, eddyX: 0, gustX: 0, gustY: 0,
    running: running, speed: running ? 1 : 0
  }
}

function countFor(width, height, amount) {
  if (!(width > 0) || !(height > 0) || !(amount > 0)) return 0
  var n = Math.round(MAX_FLAKES * clamp(amount, 0, 1) * width * height / FULL_AREA)
  return clamp(n, 1, MAX_FLAKES)
}

// Depth 0 (far) to 1 (near). Mostly mid sizes, a few near ones; size sets the
// mass, and with it the terminal speed, so near flakes fall faster.
function shape(w, f) {
  var r = random(w), size
  if (r < 0.34) { size = between(w, 5, 8); f.layer = 0; f.design = 0 }
  else if (r < 0.88) { size = between(w, 12, 19); f.layer = 1; f.design = 1 + Math.floor(random(w) * DESIGNS) }
  else { size = between(w, 21, 26); f.layer = 2; f.design = 1 + Math.floor(random(w) * DESIGNS) }
  f.depth = (size - 5) / 21
  f.size = size * w.unit * w.sizeScale
  f.mass = 0.25 + 0.75 * f.depth
  f.terminal = (22 + 58 * Math.pow(f.depth, 0.8)) * between(w, 0.88, 1.12) * w.unit
  f.phase = random(w) * Math.PI * 2
  f.flutter = between(w, 1.1, 2.3)                                   // rad/s
  f.sway = between(w, 7, 20) * (1.15 - 0.5 * f.depth) * w.unit       // px/s
  f.spinRest = between(w, 6, 28) * (random(w) < 0.5 ? -1 : 1)        // deg/s
  f.angle = random(w) * 360
  f.spin = f.spinRest
  f.vx = wind(w, 0) * drag(f)
  f.vy = f.terminal
  f.melt = -1                                                        // s resting, -1 falling
  f.meltFor = between(w, 1.1, 2)
  f.scale = 1
  f.alpha = f.fade
  f.dirty = true                                                     // look changed
  f.fx = true                                                        // scale/alpha changed
  return f
}

// How much of the wind a flake takes: light ones are pushed about more.
function drag(f) { return 1.25 - 0.6 * f.mass }

// A smooth breeze with slow gusts, different up high and near the ground.
function wind(w, y) {
  var t = w.t, k = y / (w.unit || 1)
  var breeze = 9 * Math.sin(t * 0.071 + k * 0.0016) + 6 * Math.sin(t * 0.163 - k * 0.0043 + 1.7)
  var swell = Math.max(0, Math.sin(t * 0.097 + 0.6) * Math.sin(t * 0.041 + 2.2))
  var gust = 30 * swell * swell * (0.7 + 0.3 * Math.sin(t * 0.53 + k * 0.007))
  return (breeze + gust) * w.unit
}

function spawnAbove(w, f) {
  shape(w, f)
  f.x = random(w) * w.w
  f.y = -f.size - random(w) * w.h * 0.12
}

function spawnAnywhere(w, fade) {
  var f = shape(w, { fade: fade, dying: false })
  f.x = random(w) * w.w
  f.y = between(w, -f.size, Math.max(0, w.h - w.drift * 1.3 - f.size))
  return f
}

// Brings the flakes to what the area and amount call for. The first fill is
// whole; later ones fade in or out, unless stopped, where nothing could fade.
function reconcile(w) {
  var want = countFor(w.w, w.h, w.amount), fs = w.flakes, still = w.speed <= 0
  var first = fs.length === 0, live = 0, i
  for (i = 0; i < fs.length; i++) if (!fs[i].dying) live++
  for (i = 0; i < fs.length && live < want; i++) if (fs[i].dying) { fs[i].dying = false; live++ }
  for (; live < want; live++) fs.push(spawnAnywhere(w, first || still ? 1 : 0))
  for (i = fs.length - 1; i >= 0 && live > want; i--) if (!fs[i].dying) { fs[i].dying = true; live-- }
  if (still) for (i = fs.length - 1; i >= 0; i--) if (fs[i].dying) remove(w, i)
}

function remove(w, i) {
  var last = w.flakes.pop()
  if (i < w.flakes.length) {
    w.flakes[i] = last
    last.dirty = last.fx = true
  }
}

function setAmount(w, amount) {
  w.amount = clamp(Number(amount) || 0, 0, 1)
  reconcile(w)
}

function resize(w, width, height) {
  if (!(width > 0) || !(height > 0) || (width === w.w && height === w.h)) return
  if (w.w > 0) for (var i = 0; i < w.flakes.length; i++) {
    var f = w.flakes[i]
    f.x *= width / w.w
    f.y *= height / w.h
  }
  w.w = width
  w.h = height
  buildColumns(w)
  reconcile(w)
}

// The drift: a height per column, each with its own uneven ceiling.
function setDrift(w, cap) {
  cap = Math.max(0, Number(cap) || 0)
  if (cap === w.drift) return
  var k = w.drift > 0 ? cap / w.drift : 0
  w.drift = cap
  if (k > 0 && w.columns.length) {
    for (var i = 0; i < w.columns.length; i++) { w.columns[i] *= k; w.limits[i] *= k }
    w.driftDirty = true
  } else {
    w.columns = []
    buildColumns(w)
  }
}

function contour(x) {
  return 0.8 + 0.24 * Math.sin(x * 0.0061 + 0.7) + 0.2 * Math.sin(x * 0.0157 + 2.3) + 0.11 * Math.cos(x * 0.034 - 1.1)
}

function sample(list, t) {
  var i = clamp(Math.floor(t), 0, list.length - 1), j = Math.min(i + 1, list.length - 1)
  return mix(list[i], list[j], clamp(t - i, 0, 1))
}

function buildColumns(w) {
  var old = w.columns
  w.columns = []
  w.limits = []
  w.driftDirty = true
  if (!(w.drift > 0) || !(w.w > 0)) return
  var n = Math.max(2, Math.ceil(w.w / (COLUMN * w.unit)) + 1)
  for (var i = 0; i < n; i++) {
    var limit = w.drift * contour(i / (n - 1) * w.w / w.unit)
    w.limits.push(limit)
    w.columns.push(old.length ? Math.min(limit, sample(old, i / (n - 1) * (old.length - 1))) : limit * 0.65)
  }
}

function groundAt(w, x) {
  if (!w.columns.length) return 0
  return sample(w.columns, clamp(x / w.w, 0, 1) * (w.columns.length - 1))
}

// Divergence-free (curl-type) 2D eddy field advected with the wind: derived
// from streamfunction psi(X, Y, t) = A1*sin(...) + A2*sin(...) so
// d(ux)/dx + d(uy)/dy == 0 identically. Cheap (2 cosines, zero allocations).
function eddy(w, x, y, out) {
  var u = w.unit || 1
  var X = (x - w.eddyX) / u
  var Y = y / u
  var t = w.t
  var c1 = 780 * Math.cos(0.0040 * X + 0.0085 * Y + 0.31 * t)
  var c2 = 280 * Math.cos(0.0068 * X - 0.0115 * Y + 0.47 * t + 1.9)
  var o = out || { x: 0, y: 0 }
  o.x = (0.0085 * c1 - 0.0115 * c2) * u
  o.y = -(0.0040 * c1 + 0.0068 * c2) * u
  return o
}

// Add a wind impulse (horizontal, optional vertical) in normalized units
// (e.g. +-0.65 for a workspace switch, 0.35 vertical for a dashboard puff).
// Decays exponentially over ~1.2 s of simulation time so a gust queued on a
// covered workspace plays as the snow wakes.
function gust(w, strength, verticalStrength) {
  if (!w) return
  var u = w.unit || 1
  var sx = clamp(Number(strength) || 0, -2, 2)
  var sy = clamp(Number(verticalStrength) || 0, -2, 2)
  w.gustX = clamp(w.gustX + sx * GUST_MAX * u, -2.2 * GUST_MAX * u, 2.2 * GUST_MAX * u)
  w.gustY = clamp(w.gustY + sy * GUST_MAX * u, -1.6 * GUST_MAX * u, 1.6 * GUST_MAX * u)
}

// A landed flake adds a little, spread over its neighbours so no spike grows.
function deposit(w, x, size) {
  var n = w.columns.length
  if (!n) return
  var at = Math.round(clamp(x / w.w, 0, 1) * (n - 1))
  var add = 0.16 * size / 14
  var spread = [0.25, 0.6, 1, 0.6, 0.25]
  for (var d = -2; d <= 2; d++) {
    var i = at + d
    if (i < 0 || i >= n) continue
    var h = Math.min(w.limits[i], w.columns[i] + add * spread[d + 2])
    if (h !== w.columns[i]) { w.columns[i] = h; w.driftDirty = true }
  }
}

// Slump drift columns to angle of repose and shift a little downwind on
// strong gusts. Mass-conserving and strictly capped by w.limits[i].
function stepDrift(w, dt, groundWind) {
  var c = w.columns, lim = w.limits, n = c.length
  if (n < 2) return
  var dx = w.w / (n - 1)
  var maxDiff = DRIFT_REPOSE * dx
  var slumpRate = 1 - Math.exp(-dt * 2.5)
  var i, diff, move
  for (i = 0; i < n - 1; i++) {
    diff = c[i] - c[i + 1]
    if (diff > maxDiff) {
      move = Math.min((diff - maxDiff) * 0.5 * slumpRate, c[i], lim[i + 1] - c[i + 1])
      if (move > 1e-5) { c[i] -= move; c[i + 1] += move; w.driftDirty = true }
    } else if (diff < -maxDiff) {
      move = Math.min((-diff - maxDiff) * 0.5 * slumpRate, c[i + 1], lim[i] - c[i])
      if (move > 1e-5) { c[i + 1] -= move; c[i] += move; w.driftDirty = true }
    }
  }
  var u = w.unit || 1
  var thresh = DRIFT_WIND_THRESH * u
  if (Math.abs(groundWind) > thresh) {
    var excess = (Math.abs(groundWind) - thresh) / u
    var rate = Math.min(0.45, excess * 0.008) * dt
    var j, take
    if (groundWind > 0) {
      for (i = n - 2; i >= 0; i--) {
        j = i + 1
        take = Math.min(c[i] * rate, lim[j] - c[j])
        if (take > 1e-5) { c[i] -= take; c[j] += take; w.driftDirty = true }
      }
    } else {
      for (i = 1; i < n; i++) {
        j = i - 1
        take = Math.min(c[i] * rate, lim[j] - c[j])
        if (take > 1e-5) { c[i] -= take; c[j] += take; w.driftDirty = true }
      }
    }
  }
}

function setRunning(w, running) { w.running = !!running }

// Whether anything is left to animate: false once eased to a stop.
function active(w) { return w.running || w.speed > 0 }

// dt is wall time. Time runs at `speed` (0..1), which eases towards running.
function advance(w, dt) {
  dt = clamp(Number(dt) || 0, 0, MAX_DT)
  var from = w.speed
  w.speed = w.running ? Math.min(1, from + dt / EASE_UP) : Math.max(0, from - dt / EASE_DOWN)
  var v = (from + w.speed) / 2
  var sim = dt * v * v * (3 - 2 * v)
  if (sim <= 0) return
  var n = Math.max(1, Math.ceil(sim / SUBSTEP - 1e-6))
  for (var i = 0; i < n; i++) step(w, sim / n)
}

function step(w, dt) {
  w.t += dt
  var u = w.unit || 1
  // Advect eddy field gently with the mid-screen breeze.
  var baseMidWind = wind(w, w.h * 0.5)
  w.eddyX += baseMidWind * 0.65 * dt
  // Decay active gust impulse over ~1.2 s of simulation time.
  if (w.gustX !== 0 || w.gustY !== 0) {
    var decay = Math.exp(-dt / GUST_TAU)
    w.gustX *= decay
    w.gustY *= decay
    if (Math.abs(w.gustX) < 0.05 * u) w.gustX = 0
    if (Math.abs(w.gustY) < 0.05 * u) w.gustY = 0
  }
  var gx = w.gustX, gy = w.gustY
  var fs = w.flakes, g = GRAVITY * u
  var e = _eddy
  for (var i = fs.length - 1; i >= 0; i--) {
    var f = fs[i]
    if (f.dying || f.fade < 1) {
      f.fade = clamp(f.fade + (f.dying ? -dt : dt) / FADE, 0, 1)
      if (f.dying && f.fade <= 0) { remove(w, i); continue }
      f.alpha = f.fade
      f.fx = true
    }
    if (f.melt >= 0) {
      f.melt += dt
      var m = f.melt / f.meltFor
      if (m >= 1) { spawnAbove(w, f); continue }
      var gone = clamp((m - 0.25) / 0.75, 0, 1)       // rests, then melts
      f.scale = 1 - 0.65 * gone
      f.alpha = f.fade * (1 - gone * gone)
      f.y += f.size * 0.14 * dt / f.meltFor
      f.fx = true
      continue
    }
    var air = wind(w, f.y)
    eddy(w, f.x, f.y, e)
    var airX = (air + gx) * drag(f) + e.x * (0.55 + 0.45 * f.depth)
    var airY = gy * drag(f) + e.y * (0.45 + 0.45 * f.depth)
    var rvx = f.vx - airX
    var rvy = f.vy - airY
    var relSpeed = Math.sqrt(rvx * rvx + rvy * rvy)
    var relNorm = clamp(relSpeed / Math.max(1, f.terminal), 0.2, 3.0)

    // Flutter responds to the flake's speed through the air.
    f.phase += f.flutter * (0.65 + 0.35 * relNorm) * dt
    var swing = Math.cos(f.phase)
    var effVt = f.terminal * (1 - 0.18 * swing * swing)

    // Blend linear (small flakes) to quadratic (big flakes) drag while
    // preserving exact terminal speed and unconditional exponential stability.
    var q = 0.8 * f.depth
    var dragFactor = (1 - q) + q * (relSpeed / Math.max(1, effVt))
    var rateY = dragFactor * (g / Math.max(1, effVt))
    var rateX = dragFactor * (g / Math.max(1, effVt * 1.45))
    f.vy += (effVt + airY - f.vy) * (1 - Math.exp(-rateY * dt))
    f.vx += (airX - f.vx) * (1 - Math.exp(-rateX * dt))

    // Spin has inertia and responds to air speed and lateral slip.
    var slip = (airX - f.vx) / u
    var spinTarget = f.spinRest * (0.7 + 0.3 * relNorm) + 45 * Math.sin(f.phase) + slip * 1.8 + (airX / u) * 0.5
    f.spin += (spinTarget - f.spin) * (1 - Math.exp(-dt / (0.4 + f.mass)))
    f.angle = (f.angle + f.spin * dt) % 360
    f.x += (f.vx + f.sway * swing * (0.75 + 0.25 * relNorm)) * dt
    f.y += f.vy * dt

    var span = w.w + f.size * 2
    if (f.x < -f.size) f.x += span
    else if (f.x > w.w + f.size) f.x -= span

    if (w.columns.length) {
      var floor = w.h - groundAt(w, f.x) - f.size * 0.25
      if (f.y >= floor) {
        f.y = floor
        f.melt = 0
        deposit(w, f.x, f.size / (w.unit * w.sizeScale))
      }
    } else if (f.y > w.h + f.size) {
      spawnAbove(w, f)
    }
  }
  if (w.columns.length) stepDrift(w, dt, wind(w, w.h) + gx)
}

// The drift's outline as SVG path data, smoothed through the column heights.
function driftPath(w, closed) {
  var c = w.columns, n = c.length
  if (!n) return ""
  var dx = w.w / (n - 1)
  function px(i) { return (i * dx).toFixed(1) }
  function py(i) { return (w.h - c[i]).toFixed(1) }
  var d = "M 0 " + py(0)
  for (var i = 1; i < n - 1; i++)
    d += " Q " + px(i) + " " + py(i) + " " + ((i + 0.5) * dx).toFixed(1) + " " + (w.h - (c[i] + c[i + 1]) / 2).toFixed(1)
  d += " L " + px(n - 1) + " " + py(n - 1)
  if (closed) d += " L " + px(n - 1) + " " + (w.h + 2) + " L 0 " + (w.h + 2) + " Z"
  return d
}
