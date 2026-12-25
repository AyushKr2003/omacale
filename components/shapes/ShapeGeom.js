.pragma library

// SPDX-License-Identifier: GPL-3.0-only AND Apache-2.0
// The Material 3 shapes MShape.qml draws, as distances from the centre, so
// that any of them can turn into any other. The corners and the way they are
// rounded are AndroidX's graphics-shapes (MaterialShapes.kt, RoundedPolygon.kt,
// Copyright The Android Open Source Project), by way of soramanew/m3shapes
// (materialshapes.cpp, roundedpolygon.cpp), which the fork draws its with.
// Tested by tests/test-shapes.js.

const PI = Math.PI

// ------------------------------------------------------------ corners
// A corner is [x, y, rounding radius, smoothing], y down.

// AndroidX's customPolygon: `pts` turned about (0.5, 0.5) `reps` times, every
// other time back to front when mirrored.
function around(pts, reps, mirror) {
  const out = []
  if (!mirror) {
    for (let k = 0; k < reps; k++) {
      const a = 2 * PI * k / reps, c = Math.cos(a), s = Math.sin(a)
      for (const p of pts) {
        const x = p[0] - 0.5, y = p[1] - 0.5
        out.push([x * c - y * s + 0.5, x * s + y * c + 0.5, p[2] || 0, p[3] || 0])
      }
    }
    return out
  }
  const ang = pts.map(p => Math.atan2(p[1] - 0.5, p[0] - 0.5)), far = pts.map(p => Math.hypot(p[0] - 0.5, p[1] - 0.5))
  const n = reps * 2, step = 2 * PI / n
  for (let k = 0; k < n; k++) {
    for (let j = 0; j < pts.length; j++) {
      const back = k % 2 === 1, i = back ? pts.length - 1 - j : j
      if (back && i === 0) continue
      const a = step * k + (back ? step - ang[i] + 2 * ang[0] : ang[i])
      out.push([Math.cos(a) * far[i] + 0.5, Math.sin(a) * far[i] + 0.5, pts[i][2] || 0, pts[i][3] || 0])
    }
  }
  return out
}
function star(n, inner, r, turn) {
  const out = []
  for (let i = 0; i < n * 2; i++) {
    const a = PI / n * i + (turn || 0), d = i % 2 ? inner : 1
    out.push([d * Math.cos(a), d * Math.sin(a), r, 0])
  }
  return out
}
function regular(n, radii, turn) {
  return radii.map((r, i) => [Math.cos(2 * PI / n * i + turn), Math.sin(2 * PI / n * i + turn), r, 0])
}
function box(w, h, radii) {
  return [[w / 2, h / 2], [-w / 2, h / 2], [-w / 2, -h / 2], [w / 2, -h / 2]].map((p, i) => [p[0], p[1], radii[i], 0])
}
const CORNERS = {
  circle: () => regular(10, Array(10).fill(Math.cos(PI / 10)), 0),
  oval: () => regular(8, Array(8).fill(Math.cos(PI / 8)), 0),
  square: () => box(1, 1, [0.3, 0.3, 0.3, 0.3]),
  slanted: () => around([[0.926, 0.970, 0.189, 0.811], [-0.021, 0.967, 0.187, 0.057]], 2),
  arch: () => regular(4, [1, 1, 0.2, 0.2], -0.75 * PI),
  fan: () => around([[1.004, 1, 0.148, 0.417], [0, 1, 0.151], [0, -0.003, 0.148], [0.978, 0.02, 0.803]], 1),
  arrow: () => around([[0.5, 0.892, 0.313], [-0.216, 1.05, 0.207], [0.499, -0.16, 0.215, 1], [1.225, 1.06, 0.211]], 1),
  semiCircle: () => box(1.6, 1, [0.2, 0.2, 1, 1]),
  pill: () => around([[0.961, 0.039, 0.426], [1.001, 0.428], [1, 0.609, 1]], 2, true),
  triangle: () => regular(3, [0.2, 0.2, 0.2], -PI / 2),
  diamond: () => around([[0.5, 1.096, 0.151, 0.524], [0.04, 0.5, 0.159]], 2),
  clamShell: () => around([[0.171, 0.841, 0.159], [-0.02, 0.5, 0.14], [0.17, 0.159, 0.159]], 2),
  pentagon: () => around([[0.5, -0.009, 0.172], [1.03, 0.365, 0.164], [0.828, 0.97, 0.169]], 1, true),
  gem: () => around([[0.499, 1.023, 0.241, 0.778], [-0.005, 0.792, 0.208], [0.073, 0.258, 0.228], [0.433, 0, 0.491]], 1, true),
  sunny: () => star(8, 0.8, 0.15),
  verySunny: () => around([[0.5, 1.08, 0.085], [0.358, 0.843, 0.085]], 8),
  cookie4: () => around([[1.237, 1.236, 0.258], [0.5, 0.918, 0.233]], 4),
  cookie6: () => around([[0.723, 0.884, 0.394], [0.5, 1.099, 0.398]], 6),
  cookie7: () => star(7, 0.75, 0.5, -PI / 2),
  cookie9: () => star(9, 0.8, 0.5, -PI / 2),
  cookie12: () => star(12, 0.8, 0.5, -PI / 2),
  ghostish: () => around([[0.5, 0, 1], [1, 0, 1], [1, 1.14, 0.254, 0.106], [0.575, 0.906, 0.253]], 1, true),
  clover4: () => around([[0.5, 0.074], [0.725, -0.099, 0.476]], 4, true),
  clover8: () => around([[0.5, 0.036], [0.758, -0.101, 0.209]], 8),
  burst: () => around([[0.5, -0.006, 0.006], [0.592, 0.158, 0.006]], 12),
  softBurst: () => around([[0.193, 0.277, 0.053], [0.176, 0.055, 0.053]], 10),
  boom: () => around([[0.457, 0.296, 0.007], [0.5, -0.051, 0.007]], 15),
  softBoom: () => around([[0.733, 0.454], [0.839, 0.437, 0.532], [0.949, 0.449, 0.439, 1], [0.998, 0.478, 0.174]], 16, true),
  flower: () => around([[0.37, 0.187], [0.416, 0.049, 0.381], [0.479, 0.001, 0.095]], 8, true),
  puffy: () => around([[0.5, 0.053], [0.545, -0.04, 0.405], [0.67, -0.035, 0.426], [0.717, 0.066, 0.574], [0.722, 0.128], [0.777, 0.002, 0.36],
    [0.914, 0.149, 0.66], [0.926, 0.289, 0.66], [0.881, 0.346], [0.94, 0.344, 0.126], [1.003, 0.437, 0.255]], 2, true),
  puffyDiamond: () => around([[0.87, 0.13, 0.146], [0.818, 0.357], [1, 0.332, 0.853]], 4, true),
  bun: () => around([[0.796, 0.5], [0.853, 0.518, 1], [0.992, 0.631, 1], [0.968, 1, 1]], 2, true),
  heart: () => around([[0.5, 0.268, 0.016], [0.792, -0.066, 0.958], [1.064, 0.276, 1], [0.501, 0.946, 0.129]], 1, true)
}
// Squashed, then turned, once rounded.
const FLAT = { puffy: 0.742, oval: 0.64 }
const TURN = { oval: -PI / 4 }

// ------------------------------------------------------------ rounding
function unit(v) { const d = Math.hypot(v[0], v[1]); return d > 0 ? [v[0] / d, v[1] / d] : [0, 0] }
function at(c, t) {
  const u = 1 - t, a = u * u * u, b = 3 * t * u * u, d = 3 * t * t * u, e = t * t * t
  return [c[0] * a + c[2] * b + c[4] * d + c[6] * e, c[1] * a + c[3] * b + c[5] * d + c[7] * e]
}
// From the side into the arc (computeFlankingCurve).
function flank(cut, smooth, corner, side, here, there, mid, r) {
  const dir = unit([side[0] - corner[0], side[1] - corner[1]])
  const start = [corner[0] + dir[0] * cut * (1 + smooth), corner[1] + dir[1] * cut * (1 + smooth)]
  const p = [here[0] + ((here[0] + there[0]) / 2 - here[0]) * smooth, here[1] + ((here[1] + there[1]) / 2 - here[1]) * smooth]
  const out = unit([p[0] - mid[0], p[1] - mid[1]]), end = [mid[0] + out[0] * r, mid[1] + out[1] * r]
  // Where the side meets the arc's tangent at the end.
  const tan = [-out[1], out[0]], nrm = [-tan[1], tan[0]]
  const den = dir[0] * nrm[0] + dir[1] * nrm[1], num = (end[0] - side[0]) * nrm[0] + (end[1] - side[1]) * nrm[1]
  const cross = Math.abs(den) < 1e-4 ? here : [side[0] + dir[0] * num / den, side[1] + dir[1] * num / den]
  return [start[0], start[1], (start[0] + cross[0] * 2) / 3, (start[1] + cross[1] * 2) / 3, cross[0], cross[1], end[0], end[1]]
}
// The arc as the one curve AndroidX draws it with (Cubic.circularArc).
function arc(o, from, to) {
  const a = unit([from[0] - o[0], from[1] - o[1]]), b = unit([to[0] - o[0], to[1] - o[1]])
  const cos = a[0] * b[0] + a[1] * b[1]
  if (cos > 0.999) return [from[0], from[1], from[0], from[1], to[0], to[1], to[0], to[1]]
  const way = -a[1] * (to[0] - o[0]) + a[0] * (to[1] - o[1]) >= 0 ? 1 : -1
  const k = way * Math.hypot(from[0] - o[0], from[1] - o[1]) * 4 / 3 * (Math.sqrt(2 * (1 - cos)) - Math.sqrt(1 - cos * cos)) / (1 - cos)
  return [from[0], from[1], from[0] - a[1] * k, from[1] + a[0] * k, to[0] + b[1] * k, to[1] - b[0] * k, to[0], to[1]]
}
// A curve's two halves, as eight points.
function halves(c) {
  const mid = (i, j) => [(i[0] + j[0]) / 2, (i[1] + j[1]) / 2]
  const p = [0, 2, 4, 6].map(i => [c[i], c[i + 1]]), a = mid(p[0], p[1]), b = mid(p[1], p[2]), d = mid(p[2], p[3]), e = mid(a, b), f = mid(b, d)
  return [p[0], a, e, mid(e, f), f, d, p[3]]
}
// The outline as a run of points about the middle of its box, whose longer
// side goes from -1 to 1. The box is AndroidX's quick one (`normalized`), round
// the curves' handles, so most shapes come a little short of it.
const outlines = {}
function outline(name) {
  if (outlines[name]) return outlines[name]
  const v = CORNERS[name](), n = v.length, out = [], handles = []
  const hold = c => { for (let j = 0; j < 8; j += 2) handles.push([c[j], c[j + 1]]) }
  const c = v.map((p, i) => {
    const a = unit([v[(i + n - 1) % n][0] - p[0], v[(i + n - 1) % n][1] - p[1]]), b = unit([v[(i + 1) % n][0] - p[0], v[(i + 1) % n][1] - p[1]])
    const cos = a[0] * b[0] + a[1] * b[1], sin = Math.sqrt(Math.max(0, 1 - cos * cos)), cut = sin > 1e-3 ? p[2] * (cos + 1) / sin : 0
    return { a, b, cut, full: cut * (1 + p[3]) }
  })
  // What a side has for the two corners on it: the arcs first, their
  // smoothing with what is left.
  const share = v.map((p, i) => {
    const q = v[(i + 1) % n], d = Math.hypot(p[0] - q[0], p[1] - q[1]), arcs = c[i].cut + c[(i + 1) % n].cut, full = c[i].full + c[(i + 1) % n].full
    return arcs > d ? [d / arcs, 0] : full > d ? [1, (d - arcs) / (full - arcs)] : [1, 1]
  })
  const N = 12
  for (let i = 0; i < n; i++) {
    const p = v[i], k = c[i], got = [share[(i + n - 1) % n], share[i]].map(s => k.cut * s[0] + (k.full - k.cut) * s[1])
    const room = Math.min(got[0], got[1])
    if (k.cut < 1e-4 || room < 1e-4 || p[2] < 1e-4) { out.push([p[0], p[1]]); handles.push([p[0], p[1]]); continue }
    const cut = Math.min(room, k.cut), r = p[2] * cut / k.cut
    const sm = got.map(g => g > k.full ? p[3] : g > k.cut ? p[3] * (g - k.cut) / (k.full - k.cut) : 0)
    const mid = unit([(k.a[0] + k.b[0]) / 2, (k.a[1] + k.b[1]) / 2]), far = Math.hypot(r, cut)
    const o = [p[0] + mid[0] * far, p[1] + mid[1] * far]
    const h = [p[0] + k.a[0] * cut, p[1] + k.a[1] * cut], t = [p[0] + k.b[0] * cut, p[1] + k.b[1] * cut]
    const f0 = flank(cut, sm[0], p, v[(i + n - 1) % n], h, t, o, r), f2 = flank(cut, sm[1], p, v[(i + 1) % n], t, h, o, r)
    const bend = arc(o, [f0[6], f0[7]], [f2[6], f2[7]])
    hold(f0); hold(f2)
    // The first corner's arc is cut in two there, for the outline to start in it.
    if (i === 0) handles.push(...halves(bend)); else hold(bend)
    for (let j = 0; j < N; j++) out.push(at(f0, j / N))
    const a0 = Math.atan2(f0[7] - o[1], f0[6] - o[0])
    let da = Math.atan2(f2[7] - o[1], f2[6] - o[0]) - a0
    da -= 2 * PI * Math.round(da / (2 * PI))
    for (let j = 0; j < N; j++) out.push([o[0] + r * Math.cos(a0 + da * j / N), o[1] + r * Math.sin(a0 + da * j / N)])
    for (let j = 0; j <= N; j++) out.push(at(f2, 1 - j / N))
  }
  const flat = FLAT[name] || 1, turn = TURN[name] || 0, c0 = Math.cos(turn), s0 = Math.sin(turn)
  for (const q of out.concat(handles)) { const x = q[0], y = q[1] * flat; q[0] = x * c0 - y * s0; q[1] = x * s0 + y * c0 }
  let x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity
  for (const q of handles) { x0 = Math.min(x0, q[0]); x1 = Math.max(x1, q[0]); y0 = Math.min(y0, q[1]); y1 = Math.max(y1, q[1]) }
  const s = 2 / Math.max(x1 - x0, y1 - y0)
  return outlines[name] = out.map(q => [(q[0] - (x0 + x1) / 2) * s, (q[1] - (y0 + y1) / 2) * s])
}

// ------------------------------------------------------------ distances
const cache = {}
function hasShape(name) {
  return typeof name === "string" && Object.prototype.hasOwnProperty.call(CORNERS, name)
}
// The outline's distance from the centre at `samples` even angles from 0
// (right) clockwise, 1 being half the item. Every shape here is one a ray
// from the centre leaves only once.
function radii(name, samples) {
  const key = name + ":" + samples
  if (cache[key]) return cache[key]
  const out = new Array(samples), step = 2 * PI / samples
  for (let i = 0; i < samples; i++) out[i] = CORNERS[name] ? 0 : 1
  if (!CORNERS[name]) return cache[key] = out
  const pts = outline(name)
  for (let i = 0; i < pts.length; i++) {
    const a = pts[i], b = pts[(i + 1) % pts.length], ex = b[0] - a[0], ey = b[1] - a[1]
    const from = Math.atan2(a[1], a[0])
    let turn = Math.atan2(b[1], b[0]) - from
    turn -= 2 * PI * Math.round(turn / (2 * PI))
    const hi = Math.max(from, from + turn) / step + 1e-6
    for (let k = Math.ceil(Math.min(from, from + turn) / step - 1e-6); k <= hi; k++) {
      const dx = Math.cos(k * step), dy = Math.sin(k * step), det = ex * dy - ey * dx
      const r = Math.abs(det) < 1e-9 ? Math.max(Math.hypot(a[0], a[1]), Math.hypot(b[0], b[1])) : (ex * a[1] - ey * a[0]) / det
      const j = ((k % samples) + samples) % samples
      if (r > out[j]) out[j] = r
    }
  }
  return cache[key] = out
}
