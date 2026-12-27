.pragma library

// Pure, seeded geometry for Winter bar decorations (SnowCap).
// Tested by tests/test-winter.js. Every coordinate is finite and bounded;
// zero or tiny sizes return empty paths/lists.

function fmt(n) {
  return (Math.round(n * 100) / 100).toString()
}

function hashSeed(seed) {
  const s = seed === undefined || seed === null ? "winter" : String(seed)
  let h = 2166136261 >>> 0
  for (let i = 0; i < s.length; i++) {
    h ^= s.charCodeAt(i)
    h = Math.imul(h, 16777619) >>> 0
  }
  return h >>> 0
}

function mulberry32(a) {
  let t = a >>> 0
  return function() {
    t = (t + 0x6D2B79F5) >>> 0
    let r = Math.imul(t ^ (t >>> 15), 1 | t)
    r ^= r + Math.imul(r ^ (r >>> 7), 61 | r)
    return ((r ^ (r >>> 14)) >>> 0) / 4294967296
  }
}

function pillTopY(x, w, R) {
  if (R <= 0) return 0
  if (x < R) {
    const dx = R - x
    return R - Math.sqrt(Math.max(0, R * R - dx * dx))
  }
  if (x > w - R) {
    const dx = x - (w - R)
    return R - Math.sqrt(Math.max(0, R * R - dx * dx))
  }
  return 0
}

// Catmull-Rom spline appended as smooth cubic Bezier segments from pts[0].
// Optional yBounds = [minY, maxY] clamps control points so spline handles
// never overshoot the envelope.
function smoothSegs(pts, moveFirst, yBounds) {
  if (!pts.length) return ""
  let d = moveFirst ? "M" + fmt(pts[0][0]) + " " + fmt(pts[0][1]) : "L" + fmt(pts[0][0]) + " " + fmt(pts[0][1])
  if (pts.length === 1) return d
  if (pts.length === 2) return d + "L" + fmt(pts[1][0]) + " " + fmt(pts[1][1])
  for (let i = 0; i < pts.length - 1; i++) {
    const p0 = pts[Math.max(0, i - 1)]
    const p1 = pts[i]
    const p2 = pts[i + 1]
    const p3 = pts[Math.min(pts.length - 1, i + 2)]
    const c1x = p1[0] + (p2[0] - p0[0]) / 6
    let c1y = p1[1] + (p2[1] - p0[1]) / 6
    const c2x = p2[0] - (p3[0] - p1[0]) / 6
    let c2y = p2[1] - (p3[1] - p1[1]) / 6
    if (yBounds) {
      c1y = clamp(c1y, yBounds[0], yBounds[1])
      c2y = clamp(c2y, yBounds[0], yBounds[1])
    }
    d += "C" + fmt(c1x) + " " + fmt(c1y) + " " + fmt(c2x) + " " + fmt(c2y) + " " + fmt(p2[0]) + " " + fmt(p2[1])
  }
  return d
}

function clamp(v, lo, hi) {
  return Math.max(lo, Math.min(hi, v))
}

// How full the cap is at x, from CapModel's columns over xL..xR (none: full).
function fillAt(fill, x, xL, xR) {
  if (!fill || !fill.length) return 1
  const t = clamp((x - xL) / (xR - xL) * fill.length - 0.5, 0, fill.length - 1)
  const i = Math.min(Math.floor(t), fill.length - 2)
  return fill[i] + (fill[i + 1] - fill[i]) * (t - i)
}

// Where the cap starts and ends along the pill's top.
function snowCapSpan(w, h, r, vertical, scale) {
  if (vertical) {
    const R = Math.max(0, Math.min(isFinite(r) ? r : w / 2, w / 2))
    const half = Math.min(R > 0 ? R * 0.94 : w * 0.42, w * 0.4)
    return { left: w / 2 - half, right: w / 2 + half, radius: R }
  }
  const R = Math.max(0, Math.min(isFinite(r) ? r : h / 2, Math.min(w, h) / 2))
  const inset = Math.min(R * 0.58, w * 0.14)
  return { left: inset, right: w - inset, radius: R }
}

function verticalSnowCap(w, r, scale, rng, fill) {
  const R = Math.max(0, Math.min(isFinite(r) ? r : w / 2, w / 2))
  const cx = w / 2
  const spanRatio = 0.39 + rng() * 0.03
  const halfSpan = Math.min(R > 0 ? R * 0.94 : w * 0.42, w * spanRatio)
  if (halfSpan < 3 * scale) return { body: "", lip: "" }

  const centerThick = (3.4 + rng() * 0.85) * scale
  const liftMax = Math.min(1.5 * scale, (1.05 + rng() * 0.35) * scale)
  const p1 = rng() * Math.PI * 2
  const p2 = rng() * Math.PI * 2

  const topPts = []
  const botPts = []
  const lipTopPts = []
  const lipBotPts = []
  const N = 16
  for (let i = 0; i <= N; i++) {
    const u = -1 + (2 * i) / N
    const x = cx + u * halfSpan
    const yPill = pillTopY(x, w, R)
    const taper = Math.max(0, 1 - u * u)
    const lump = clamp(1 + 0.14 * Math.sin(u * Math.PI * 2.1 + p1) + 0.07 * Math.cos(u * Math.PI * 3.9 + p2), 0.72, 1.18)
    const full = fillAt(fill, x, cx - halfSpan, cx + halfSpan)
    const lift = liftMax * taper * full
    const thick = i === 0 || i === N ? 0 : Math.min(4.9 * scale, centerThick * Math.pow(taper, 0.74) * lump) * full
    topPts.push([x, yPill - lift])
    botPts.push([x, yPill + thick])

    const lu = u / 0.88
    if (Math.abs(lu) <= 1) {
      const lt = Math.max(0, 1 - lu * lu)
      const lipThick = Math.min(thick * 0.42, 1.35 * scale) * Math.pow(lt, 0.7)
      lipTopPts.push([x, yPill + thick - lipThick])
      lipBotPts.push([x, yPill + thick])
    }
  }

  const vBounds = [-1.5 * scale, R + 5 * scale]
  const body = smoothSegs(topPts, true, vBounds) + smoothSegs(botPts.slice().reverse(), false, vBounds) + "Z"
  const lip = lipTopPts.length >= 3
    ? smoothSegs(lipTopPts, true, vBounds) + smoothSegs(lipBotPts.slice().reverse(), false, vBounds) + "Z"
    : ""
  return { body: body, lip: lip }
}

function horizontalSnowCap(w, h, r, scale, rng, fill, sway) {
  const R = Math.max(0, Math.min(isFinite(r) ? r : h / 2, Math.min(w, h) / 2))
  const inset = Math.min(R * 0.58, w * 0.14)
  const xL = inset
  const xR = w - inset
  const span = xR - xL
  if (span < 6 * scale) return { body: "", lip: "" }

  const baseDepth = Math.min(h * 0.13, (3.2 + rng() * 0.85) * scale)
  const liftMax = Math.min(1.5 * scale, (1.0 + rng() * 0.35) * scale)
  const ramp = Math.min(R > 0 ? R * 0.9 : 8 * scale, span * 0.25)
  const p1 = rng() * Math.PI * 2
  const p2 = rng() * Math.PI * 2
  const maxY = Math.min(h * 0.23, 9.2 * scale)

  // Plan rounded icicles along the flat top (roughly one every 40px at 1x).
  const flatL = Math.max(xL + 8 * scale, R + 5 * scale)
  const flatR = Math.min(xR - 8 * scale, w - R - 5 * scale)
  const flatSpan = flatR - flatL
  const icicles = []
  if (flatSpan >= 28 * scale) {
    const count = Math.max(1, Math.floor((flatSpan + 12 * scale) / (40 * scale)))
    const step = flatSpan / count
    for (let k = 0; k < count; k++) {
      const ix = flatL + (k + 0.25 + rng() * 0.5) * step
      const hw = (2.0 + rng() * 0.7) * scale
      const len = Math.min(Math.max(0, maxY - baseDepth), (3.0 + rng() * 1.5) * scale)
      if (len >= 1.8 * scale && ix - hw > flatL - 2 * scale && ix + hw < flatR + 2 * scale)
        icicles.push({ x: ix, hw: hw, len: len })
    }
  }

  function topAt(x) {
    const dEdge = Math.min(x - xL, xR - x)
    const t = ramp > 0 ? clamp(dEdge / ramp, 0, 1) : 1
    const s = Math.sin(t * Math.PI * 0.5)
    return pillTopY(x, w, R) - liftMax * s * fillAt(fill, x, xL, xR)
  }

  function baseAt(x) {
    if (x <= xL || x >= xR) return pillTopY(x, w, R)
    const dEdge = Math.min(x - xL, xR - x)
    const t = ramp > 0 ? clamp(dEdge / ramp, 0, 1) : 1
    const taper = Math.sin(t * Math.PI * 0.5)
    const wave = 1 + 0.14 * Math.sin(x / (18 * scale) + p1) + 0.08 * Math.cos(x / (9.5 * scale) + p2)
    return pillTopY(x, w, R) + clamp(baseDepth * taper * wave * fillAt(fill, x, xL, xR), 0, maxY)
  }

  const topSamples = Math.max(10, Math.min(48, Math.round(span / (14 * scale))))
  const topPts = []
  for (let i = 0; i <= topSamples; i++) {
    const x = xL + (span * i) / topSamples
    topPts.push([x, topAt(x)])
  }

  // Lower edge sampled left-to-right, splicing rounded icicles where placed.
  const botSamples = Math.max(12, Math.min(64, Math.round(span / (10 * scale))))
  const rawXs = []
  for (let i = 0; i <= botSamples; i++) rawXs.push(xL + (span * i) / botSamples)

  const botPts = []
  let icIdx = 0
  for (let i = 0; i < rawXs.length; i++) {
    const x = rawXs[i]
    while (icIdx < icicles.length && icicles[icIdx].x + icicles[icIdx].hw <= x) {
      const ic = icicles[icIdx]
      const yBase = Math.min(baseAt(ic.x), maxY - ic.len)
      const tipY = Math.min(maxY, yBase + ic.len)
      botPts.push([ic.x - ic.hw, baseAt(ic.x - ic.hw)])
      const swing = (sway || 0) * scale * (icIdx % 2 ? 0.7 : 1)
      botPts.push([ic.x - ic.hw * 0.55 + swing * 0.45, yBase + ic.len * 0.65])
      botPts.push([ic.x + swing, tipY])
      botPts.push([ic.x + ic.hw * 0.55 + swing * 0.45, yBase + ic.len * 0.65])
      botPts.push([ic.x + ic.hw, baseAt(ic.x + ic.hw)])
      icIdx++
    }
    const skip = icicles.some(ic => x > ic.x - ic.hw - 0.5 * scale && x < ic.x + ic.hw + 0.5 * scale)
    if (!skip) botPts.push([x, i === 0 || i === rawXs.length - 1 ? pillTopY(x, w, R) : baseAt(x)])
  }
  if (botPts.length < 2) {
    botPts.length = 0
    botPts.push([xL, pillTopY(xL, w, R)], [xR, pillTopY(xR, w, R)])
  }

  // Thin cooler lower lip hugging the bottom curve inside the cap.
  const lipH = Math.min(1.25 * scale, baseDepth * 0.36)
  const lipTopPts = []
  const lipBotPts = []
  for (let i = 0; i < botPts.length; i++) {
    const bx = botPts[i][0], by = botPts[i][1]
    const dEdge = Math.min(bx - xL, xR - bx)
    const fade = ramp > 0 ? clamp(dEdge / (ramp * 0.8), 0, 1) : 1
    if (fade <= 0.08) continue
    lipTopPts.push([bx, Math.max(topAt(bx), by - lipH * fade)])
    lipBotPts.push([bx, by])
  }

  const hBounds = [-1.5 * scale, maxY]
  const body = smoothSegs(topPts, true, hBounds) + smoothSegs(botPts.slice().reverse(), false, hBounds) + "Z"
  const lip = lipTopPts.length >= 3
    ? smoothSegs(lipTopPts, true, hBounds) + smoothSegs(lipBotPts.slice().reverse(), false, hBounds) + "Z"
    : ""
  return { body: body, lip: lip }
}

// Returns { body, lip } SVG paths in pill coordinates (origin = top-left of pill).
// On a vertical bar the path does NOT depend on `h` (apart from returning "" when
// `h` is zero/tiny or non-finite). `fill` and `sway` are CapModel's moving snow.
function snowCapPaths(w, h, r, vertical, scale, seed, fill, sway) {
  const s = scale === undefined ? 1 : scale
  if (!isFinite(w) || !isFinite(h) || !isFinite(s) || w <= 0 || h <= 0 || s <= 0)
    return { body: "", lip: "" }
  if (vertical) {
    if (w < 8 * s || h < 8 * s) return { body: "", lip: "" }
    return verticalSnowCap(w, r, s, mulberry32(hashSeed(seed)), fill)
  }
  if (w < 14 * s || h < 8 * s) return { body: "", lip: "" }
  return horizontalSnowCap(w, h, r, s, mulberry32(hashSeed(seed)), fill, sway)
}

// ------------------------------------------------------------------ hat
// Two damped pendulums for WinterHat.qml, in degrees: the hat rocks where it
// sits, the pompom hangs on a softer spring and lags behind it.
function createHat() { return { hat: 0, hatV: 0, pom: 0, pomV: 0, t: 0, moving: false } }

function hatReset(s) { s.hat = s.hatV = s.pom = s.pomV = s.t = 0; s.moving = false }

function hatKick(s, strength) {
  const k = clamp(Number(strength) || 0, -1, 1)
  if (!k) return
  s.hatV = clamp(s.hatV + k * 150, -200, 200)
  s.t = 0
  s.moving = true
}

function hatStep(s, dt) {
  if (!s.moving) return false
  dt = clamp(Number(dt) || 0, 0, 0.1)
  if (!dt) return true
  const n = Math.ceil(dt * 240 - 1e-6), h = dt / n
  for (let i = 0; i < n; i++) {
    const accel = -200 * s.hat - 10 * s.hatV
    s.hatV += accel * h
    s.hat += s.hatV * h
    // The pompom is dragged against the hat's acceleration.
    s.pomV += (-95 * s.pom - 7.5 * s.pomV - accel * 0.9) * h
    s.pom += s.pomV * h
    if (Math.abs(s.hat) > 9) { s.hat = clamp(s.hat, -9, 9); s.hatV = 0 }
    if (Math.abs(s.pom) > 22) { s.pom = clamp(s.pom, -22, 22); s.pomV = 0 }
    s.t += h
  }
  const still = Math.abs(s.hat) < 0.1 && Math.abs(s.hatV) < 1.5 && Math.abs(s.pom) < 0.2 && Math.abs(s.pomV) < 2
  if (still || s.t >= 2) hatReset(s)
  return s.moving
}

// ------------------------------------------------------------------ spin
// The active workspace's snowflake: a flick in the direction of travel that
// drag slows. The ac_unit glyph repeats every quarter turn (its diagonals are
// at 45 degrees, so 60 would leave it askew): it always rests as it is drawn.
const SPIN_DRAG = 4
const SPIN_MAX = 540
const SPIN_POSE = 90

function createSpin() { return { angle: 0, target: 0, moving: false } }

function spinKick(s, steps) {
  const d = Number(steps) || 0
  if (!d) return
  const turn = Math.min(SPIN_MAX, SPIN_POSE * (1 + Math.abs(d))) * Math.sign(d)
  const target = Math.round((s.target + turn) / SPIN_POSE) * SPIN_POSE
  s.target = clamp(target, Math.ceil((s.angle - SPIN_MAX) / SPIN_POSE) * SPIN_POSE,
    Math.floor((s.angle + SPIN_MAX) / SPIN_POSE) * SPIN_POSE)
  s.moving = true
}

// At rest: every pose it can head for looks like 0.
function spinStop(s) { s.angle = s.target = 0; s.moving = false }

function spinStep(s, dt) {
  if (!s.moving) return false
  dt = clamp(Number(dt) || 0, 0, 0.1)
  s.angle += (s.target - s.angle) * (1 - Math.exp(-SPIN_DRAG * dt))
  if (Math.abs(s.target - s.angle) < 0.5) spinStop(s)
  return s.moving
}
