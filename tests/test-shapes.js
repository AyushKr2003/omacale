// node tests/test-shapes.js -- the Material shapes in components/shapes/ShapeGeom.js.
const fs = require("fs"), path = require("path"), vm = require("vm"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../components/shapes/ShapeGeom.js"), "utf8").replace(".pragma library", "")
const S = vm.runInNewContext(src + "\n;({ radii, outline, hasShape, CORNERS })", { Math, Infinity })
const names = Object.keys(S.CORNERS)
const N = 360
const close = (a, b, e, m) => assert(Math.abs(a - b) <= e, m + ": " + a + " is not " + b)

for (const n of names) {
  const r = S.radii(n, N)
  assert.strictEqual(r.length, N, n)
  assert(r.every(v => isFinite(v) && v > 0.2 && v < 1.42), n + " has a hole or a spike")
  // It stays in the item, all but fills it, and sits in its middle: AndroidX
  // fits the curves' handles to the box, not the outline.
  let x0 = 9, x1 = -9, y0 = 9, y1 = -9
  r.forEach((v, i) => {
    const x = v * Math.cos(i * 2 * Math.PI / N), y = v * Math.sin(i * 2 * Math.PI / N)
    x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y)
  })
  const size = Math.max(x1 - x0, y1 - y0)
  assert(size > 1.7 && Math.max(-x0, x1, -y0, y1) < 1.001, n + " size: " + size)
  close(x0 + x1, 0, 0.1, n + " across")
  close(y0 + y1, 0, 0.1, n + " down")
}
// A ray leaves each shape once, or MShape would draw it wrong.
for (const n of Object.keys(S.CORNERS)) {
  const pts = S.outline(n)
  let sum = 0, back = 0
  pts.forEach((a, i) => {
    const b = pts[(i + 1) % pts.length]
    let d = Math.atan2(b[1], b[0]) - Math.atan2(a[1], a[0])
    d -= 2 * Math.PI * Math.round(d / (2 * Math.PI))
    sum += d
    back = Math.max(back, 0)
  })
  close(Math.abs(sum), 2 * Math.PI, 1e-6, n + " goes round once")
}
const at = (n, deg) => S.radii(n, N)[((deg % 360) + 360) % 360]
// Lobes where Material has them.
assert(at("cookie9", 270) > at("cookie9", 250), "cookie9 points up")
assert(at("cookie6", 90) > at("cookie6", 60), "cookie6 points down")
assert(at("sunny", 0) > at("sunny", 22), "sunny points right")
close(at("square", 0), 1, 1e-6, "square's side")
// 132px of the fork's circle are 131, a pixel in from the left.
close(at("circle", 0), 1, 1e-4, "circle's right"); close(at("circle", 180), 0.984, 1e-3, "circle's left"); close(at("circle", 90), 0.992, 1e-3, "circle's foot")
close(at("square", 45), 1.165, 0.01, "square corner")
// The pill leans to the right, and is wide: 45 degrees either way differ.
assert(at("pill", 315) > 1.05 && at("pill", 45) < 0.88, "pill leans right: " + at("pill", 315) + " " + at("pill", 45))
assert(at("heart", 270) < at("heart", 300), "heart's dent")
assert(at("clamShell", 90) < 0.85, "clam shell is flat")
assert.strictEqual(S.radii("nonsense", 8).join(), "1,1,1,1,1,1,1,1")
assert.strictEqual(S.hasShape("clamShell"), true)
assert.strictEqual(S.hasShape("circle"), true)
assert.strictEqual(S.hasShape("nonsense"), false)
assert.strictEqual(S.hasShape("__proto__"), false)
assert.strictEqual(S.hasShape(""), false)
assert.strictEqual(S.hasShape(null), false)
console.log("ok: " + names.length + " shapes")
