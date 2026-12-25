.pragma library

// Polar radius functions for the M3 shapes drawn by MShape.qml.

function poly(th, n, rot, round) {
  const seg = 2 * Math.PI / n
  let a = ((th - rot) % seg + seg) % seg - seg / 2
  const p = Math.cos(Math.PI / n) / Math.cos(a)
  return p * (1 - round) + Math.cos(Math.PI / n) * round * 1.08
}
function supe(th, rot, a, b, n) {
  const c = Math.abs(Math.cos(th - rot)) / a, s = Math.abs(Math.sin(th - rot)) / b
  return Math.pow(Math.pow(c, n) + Math.pow(s, n), -1 / n)
}
// Material's own outlines (androidx MaterialShapes): corners as
// [x, y, rounding radius] in a unit square, y down.
const OUTLINES = {
  gem: [[0.433, 0, 0.491], [0.567, 0, 0.491], [0.927, 0.258, 0.228], [1.005, 0.792, 0.208], [0.5, 1.023, 0.241], [-0.005, 0.792, 0.208], [0.073, 0.258, 0.228]],
  clamShell: [[0.171, 0.159, 0.159], [0.829, 0.159, 0.159], [1.02, 0.5, 0.14], [0.829, 0.841, 0.159], [0.171, 0.841, 0.159], [-0.02, 0.5, 0.14]]
}
const outlineCache = {}
// The outline as a closed run of points about its centre, corners as arcs.
function outline(name) {
  if (outlineCache[name]) return outlineCache[name]
  const v = OUTLINES[name], n = v.length, out = []
  let x0 = 9, x1 = -9, y0 = 9, y1 = -9
  // How far each corner's arc runs along its sides, and each side shared out.
  const cut = v.map((p, i) => {
    const a = v[(i + n - 1) % n], b = v[(i + 1) % n]
    const u = [a[0] - p[0], a[1] - p[1]], w = [b[0] - p[0], b[1] - p[1]]
    const half = Math.acos((u[0] * w[0] + u[1] * w[1]) / (Math.hypot(u[0], u[1]) * Math.hypot(w[0], w[1]))) / 2
    return p[2] / Math.tan(half)
  })
  for (let i = 0; i < n; i++) {
    const p = v[i], a = v[(i + n - 1) % n], b = v[(i + 1) % n]
    const la = Math.hypot(a[0] - p[0], a[1] - p[1]), lb = Math.hypot(b[0] - p[0], b[1] - p[1])
    const t = Math.min(cut[i], la * cut[i] / (cut[i] + cut[(i + n - 1) % n]), lb * cut[i] / (cut[i] + cut[(i + 1) % n]))
    const s = [p[0] + (a[0] - p[0]) * t / la, p[1] + (a[1] - p[1]) * t / la]
    const e = [p[0] + (b[0] - p[0]) * t / lb, p[1] + (b[1] - p[1]) * t / lb]
    // The arc as a rational quadratic through the corner.
    const w = Math.hypot(s[0] - e[0], s[1] - e[1]) / 2 / t
    for (let k = 0; k <= 12; k++) {
      const q = k / 12, c0 = (1 - q) * (1 - q), c1 = 2 * w * q * (1 - q), c2 = q * q, d = c0 + c1 + c2
      out.push([(c0 * s[0] + c1 * p[0] + c2 * e[0]) / d, (c0 * s[1] + c1 * p[1] + c2 * e[1]) / d])
    }
  }
  for (const q of out) { x0 = Math.min(x0, q[0]); x1 = Math.max(x1, q[0]); y0 = Math.min(y0, q[1]); y1 = Math.max(y1, q[1]) }
  return outlineCache[name] = out.map(q => [q[0] - (x0 + x1) / 2, q[1] - (y0 + y1) / 2])
}
function outlineRadius(name, th) {
  const pts = outline(name), dx = Math.cos(th), dy = Math.sin(th)
  let far = 0
  for (let i = 0; i < pts.length; i++) {
    const a = pts[i], b = pts[(i + 1) % pts.length], ex = b[0] - a[0], ey = b[1] - a[1]
    const det = ex * dy - ey * dx
    if (Math.abs(det) < 1e-12) continue
    const r = (ex * a[1] - ey * a[0]) / det, q = (dx * a[1] - dy * a[0]) / det
    if (r > 0 && q >= -1e-6 && q <= 1 + 1e-6) far = Math.max(far, r)
  }
  return far
}
function radius(name, th) {
  const PI = Math.PI
  switch (name) {
  case "square": return supe(th, 0, 1, 1, 5)
  case "slanted": return supe(th, -0.2, 1, 0.92, 4.5)
  case "oval": return supe(th, -PI / 4, 1, 0.66, 2)
  case "pill": return supe(th, -PI / 4, 1, 0.58, 3.2)
  case "triangle": return poly(th, 3, -PI / 2, 0.3)
  case "arrow": return poly(th, 3, -PI / 2, 0.22) * (Math.sin(th) > 0 ? 1 - 0.25 * Math.pow(Math.sin(th), 6) : 1)
  case "diamond": return supe(th, PI / 4, 1, 0.82, 1.35)
  case "pentagon": return poly(th, 5, -PI / 2, 0.3)
  case "gem": case "clamShell": return outlineRadius(name, th)
  case "sunny": return 0.9 + 0.1 * Math.cos(8 * th)
  case "verySunny": return 0.8 + 0.2 * Math.cos(8 * th)
  case "cookie4": return 0.86 + 0.14 * Math.cos(4 * (th - PI / 4))
  case "cookie6": return 0.9 + 0.1 * Math.cos(6 * th)
  case "cookie7": return 0.9 + 0.1 * Math.cos(7 * (th + PI / 2))
  case "cookie9": return 0.92 + 0.08 * Math.cos(9 * (th + PI / 2))
  case "cookie12": return 0.955 + 0.045 * Math.cos(12 * th)
  case "clover4": return 0.62 + 0.38 * Math.pow(Math.abs(Math.cos(2 * th - PI / 2)), 0.8)
  case "softBurst": return 0.88 + 0.12 * Math.cos(10 * th)
  case "ghostish": return Math.sin(th) > 0.2 ? 0.9 + 0.1 * Math.cos(6 * th) : 1
  case "arch": return Math.sin(th) < 0 ? 1 : supe(th, 0, 1, 1, 6)
  case "fan": return (th > Math.PI && th < 1.5 * Math.PI) ? supe(th, 0, 1, 1, 8) : 1
  default: return 1
  }
}
function radii(name, samples) {
  const out = []
  let maxX = 0, maxY = 0
  for (let i = 0; i < samples; i++) {
    const th = i / samples * 2 * Math.PI
    const r = radius(name, th)
    out.push(r)
    maxX = Math.max(maxX, Math.abs(r * Math.cos(th)))
    maxY = Math.max(maxY, Math.abs(r * Math.sin(th)))
  }
  const s = 1 / Math.max(maxX, maxY)
  return out.map(r => r * s)
}

