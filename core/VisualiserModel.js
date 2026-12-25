.pragma library

// The moving parts of the fork's visualiser, pure: VisualiserView::advance and
// its resolvers (plugin/src/Caelestia/Components/visualiserview.cpp), and
// cava's monstercat filter (Services/cavaprovider.cpp). Tested by
// tests/test-visualiser.js.
//
// The fork also listens to a beat tracker (aubio); Omacale has none, so the
// beat is only the bass kick the view already finds by itself.

var MAX_BARS = 120
var LIVE = 0.015
var STYLES = ["aurora", "bars", "wave", "dots", "glow"]
var EDGES = ["bottom", "top", "left", "right", "center"]
var GRADIENTS = ["tritone", "vertical", "horizontal", "amplitude"]

function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }
function num(v, d) { v = Number(v); return isFinite(v) ? v : d }
function styleOf(s) { return STYLES.indexOf(s) >= 0 ? s : "aurora" }
function edgeOf(p) { return Math.max(0, EDGES.indexOf(p)) }
function gradientOf(g) { return Math.max(0, GRADIENTS.indexOf(g)) }

// The four numbers each style's shader takes.
function styleFloats(style, o) {
  o = o || {}
  function f(k, d, lo, hi) { return clamp(num(o[k], d), lo, hi) }
  function b(k, d) { return (o[k] === undefined ? d : !!o[k]) ? 1 : 0 }
  switch (styleOf(style)) {
  case "bars": return [b("peakCaps", true), 0, 0, 0]
  case "wave": return [f("waveLayers", 2, 1, 3), f("waveFill", 0.45, 0.1, 0.95), f("waveCrest", 2.5, 0.5, 6), 0]
  case "dots": return [f("dotSize", 1, 0.4, 2.5), b("dotTrails", true), 0, 0]
  case "glow": return [f("glowSpread", 0.8, 0.25, 1.5), b("glowAllEdges", false), 0, 0]
  }
  return [f("auroraLayers", 3, 2, 4), f("auroraSpeed", 0.85, 0.2, 2.5), f("auroraShimmer", 0.65, 0, 1), 0]
}

// How far up from the bottom edge anything is drawn, so the window need not
// be the whole screen; the shaders' own cut-offs (their halo's 28-36px).
function reach(style, position, heightScale, height) {
  style = styleOf(style)
  if (edgeOf(position) !== 0 || style === "glow") return height
  return Math.min(height, Math.ceil(height * clamp(heightScale, 0.1, 0.8)) + (style === "aurora" ? 0 : 36))
}

// Each bar pulls its neighbours up, falling off by 1.5 a bar.
function monstercat(v) {
  var out = [], carry = 0, i
  for (i = 0; i < v.length; i++) { carry = Math.max(v[i], carry / 1.5); out.push(carry) }
  carry = 0
  for (i = v.length - 1; i >= 0; i--) { carry = Math.max(v[i], carry / 1.5); out[i] = Math.max(out[i], carry) }
  return out
}

function zeros(n) { var a = []; for (var i = 0; i < n; i++) a.push(0); return a }
function create() {
  return { value: [], peak: [], hold: [], speed: [], spark: [], time: 0, beat: 0, bass: 0, silence: 0,
    idle: 0, fade: 1, settled: false, fadedOut: false }
}
function resize(s, n) { s.value = zeros(n); s.peak = zeros(n); s.hold = zeros(n); s.speed = zeros(n); s.spark = zeros(n) }

// Whether new input is worth waking a settled view for.
function wakes(s, v) {
  var m = 0
  for (var i = 0; i < v.length; i++) m = Math.max(m, v[i])
  return m > (s.fadedOut ? LIVE : 0.001)
}

// Settings' preview with nothing playing: two waves through each other.
function preview(i, n, time) {
  var u = n > 1 ? i / (n - 1) : 0
  var a = 0.5 + 0.5 * Math.sin(u * 9 - time * 2.4), b = 0.5 + 0.5 * Math.cos(u * 17 + time * 3.7)
  return clamp((0.28 * a + 0.24 * b + 0.14) * (0.35 + 0.65 * Math.exp(-u * 1.4)), 0, 1)
}

// One frame. o: { sensitivity, attackMs, decayMs, beatReactivity, idleMode, idleTimeout }
// `demo` moves by itself while there is no sound, and never settles.
function advance(s, targets, dt, o, demo) {
  if (s.settled) return
  dt = clamp(dt, 0.0005, 0.1)
  var ms = dt * 1000, n = targets.length, i
  s.time = (s.time + dt) % 3600
  if (s.value.length !== n) resize(s, n)

  var top = 0
  for (i = 0; i < n; i++) top = Math.max(top, targets[i])
  var live = top > LIVE, synth = !!demo && !live

  // A kick: the lowest bands jump.
  var bins = Math.min(n, 4), bass = 0
  for (i = 0; i < bins; i++) bass += targets[i] / bins
  var jump = bass - s.bass
  s.bass = bass
  if (live && jump > 0.08 && o.beatReactivity > 0.001) s.beat = Math.max(s.beat, clamp(jump * 3.2, 0, 1) * o.beatReactivity)
  s.beat *= Math.exp(-ms / 140)
  if (s.beat < 0.001) s.beat = 0

  if (live || synth) {
    s.silence = 0
    s.idle = Math.max(0, s.idle - dt / 0.25)
  } else {
    s.silence += dt
    if (s.silence >= o.idleTimeout) s.idle = Math.min(1, s.idle + dt / 1.2)
  }
  var idleNow = !live && !synth && s.silence >= o.idleTimeout
  var fading = o.idleMode === "fade", to = fading && idleNow ? 0 : 1
  s.fade += (to - s.fade) * (1 - Math.exp(-ms / (to < s.fade ? 450 : 180)))
  if (Math.abs(to - s.fade) < 0.002) s.fade = to
  if (fading && idleNow && s.fade <= 0.001) {
    s.fade = 0; s.beat = 0; s.bass = 0
    resize(s, n)
    s.fadedOut = true; s.settled = true
    return
  }
  s.fadedOut = false

  var up = 1 - Math.exp(-ms / Math.max(5, o.attackMs / 3)), down = 1 - Math.exp(-ms / Math.max(10, o.decayMs / 3))
  var sens = Math.max(0, o.sensitivity), most = 0
  for (i = 0; i < n; i++) {
    var raw = synth ? preview(i, n, s.time) : targets[i]
    var want = raw > 0 && sens > 0 ? clamp(Math.pow(raw * sens, 0.92), 0, 1) : 0
    var diff = want - s.value[i]
    s.value[i] = Math.abs(diff) > 0.0005 ? s.value[i] + diff * (diff > 0 ? up : down) : want
    var v = s.value[i]
    // The peak is held, then falls.
    if (v >= s.peak[i]) { s.peak[i] = v; s.hold[i] = 0.2; s.speed[i] = 0 }
    else if (s.hold[i] > 0) s.hold[i] -= dt
    else { s.speed[i] += 1.6 * dt; s.peak[i] = Math.max(v, s.peak[i] - s.speed[i] * dt) }
    var spark = diff > 0 ? clamp(diff * 2.5, 0, 1) : 0
    s.spark[i] += (spark - s.spark[i]) * (1 - Math.exp(-ms / 90))
    if (s.spark[i] < 0.0005 && spark <= 0) s.spark[i] = 0
    most = Math.max(most, v, s.peak[i], s.spark[i])
  }
  // Ambient drifts on; the others stop once at rest.
  if (o.idleMode !== "ambient" && !fading && !live && !synth && most < 0.001 && s.beat === 0 && s.fade === to) s.settled = true
}

// Sixteen of `a` from `from`, for one Qt.matrix4x4.
function block(a, from) {
  var m = []
  for (var i = 0; i < 16; i++) m.push(a[from + i] || 0)
  return m
}
