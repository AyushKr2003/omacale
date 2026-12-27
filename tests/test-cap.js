// node tests/test-cap.js -- core/CapModel.js: the moving snow on the bar's pills.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
function load(name) {
  const c = {}
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../core", name), "utf8").replace(/^\.pragma.*$/m, ""), c)
  return c
}
const C = load("CapModel.js"), W = load("WinterModel.js")
let failed = 0
function test(name, fn) { try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) } }

const geo = (scale) => {
  scale = scale || 1
  return { left: 4 * scale, right: 36 * scale, scale: scale, surface: x => 3 * scale,
           bounds: { left: -4 * scale, top: -20 * scale, right: 44 * scale, bottom: 300 * scale } }
}
// Seconds until it rests (checking every frame), or Infinity.
function settle(s, fps, g, each) {
  for (let i = 1; i <= fps * 4; i++) {
    const moving = C.advance(s, 1 / fps, g)
    if (each) each(s)
    if (!moving) return i / fps
  }
  return Infinity
}
const mean = s => s.fill.reduce((a, b) => a + b, 0) / s.fill.length
const near = (a, b, e) => assert.ok(Math.abs(a - b) <= (e || 1e-6), a + " != " + b)

test("starts full and still", () => {
  const s = C.create("clock")
  assert.ok(C.full(s) && !s.moving && !C.advance(s, 0.016, geo()))
})

test("a jolt sheds clumps, settles within 2 s and leaves nothing in the air", () => {
  for (const fps of [20, 60, 144]) for (const k of [0.3, 0.7, 1]) {
    const s = C.create("a"), g = geo()
    assert.ok(C.jolt(s, k, 0.2, g))
    assert.ok(s.parts.length >= 8 && s.parts.length <= 13, String(s.parts.length))
    const t = settle(s, fps, g)
    assert.ok(t <= 2.05, "settled after " + t)
    assert.ok(!s.moving && !s.parts.length && s.sway === 0 && s.swayV === 0)
    assert.ok(mean(s) < 1)
  }
})

test("snow is conserved in the air, fallen and growing back", () => {
  const s = C.create("m"), g = geo(), m = C.mass(s)
  C.jolt(s, 1, 0.8, g)
  near(C.mass(s), m)
  settle(s, 60, g, x => near(C.mass(x), m))
  C.regrow(s, 10)
  near(C.mass(s), m)
})

test("repeated jolts keep 45% and never make motion endless", () => {
  const s = C.create("r"), g = geo()
  for (let i = 0; i < 60; i++) {
    C.jolt(s, 1, (i % 9) / 9, g)
    settle(s, 60, g)
  }
  assert.ok(C.held(s) >= 0.45 * C.held(C.create("r")) - 1e-6, String(C.held(s)))
  assert.ok(s.fill.every(f => f >= 0.19 && f < 1.6), String(s.fill))
  // Hammered every frame it still comes to rest once left alone.
  for (let i = 0; i < 300; i++) { C.jolt(s, 1, 0.5, g); C.advance(s, 1 / 60, g) }
  assert.ok(settle(s, 60, g) <= 2.05)
})

test("particles stay inside the bar, icicles sway a pixel at most", () => {
  const s = C.create("b"), g = geo(2)
  C.jolt(s, 1, 0.1, g)
  settle(s, 60, g, x => {
    assert.ok(Math.abs(x.sway) <= 1)
    for (const p of x.parts) {
      assert.ok(p.x >= g.bounds.left && p.x <= g.bounds.right && p.y <= g.bounds.bottom, p.x + "," + p.y)
      assert.ok(p.alpha >= 0 && p.alpha <= 1 && p.size > 0 && p.size <= 1)
    }
  })
})

test("deterministic, and much the same at any frame rate", () => {
  const run = (seed, fps) => { const s = C.create(seed); C.jolt(s, 0.8, undefined, geo()); settle(s, fps, geo()); return s }
  assert.deepStrictEqual(run("x", 60).fill.slice(), run("x", 60).fill.slice())
  assert.notDeepStrictEqual(run("x", 60).fill.slice(), run("y", 60).fill.slice())
  near(mean(run("x", 30)), mean(run("x", 120)), 0.02)
})

test("regrows fully in two to three minutes", () => {
  const s = C.create("g"), g = geo()
  for (let i = 0; i < 20; i++) { C.jolt(s, 1, 0.5, g); settle(s, 60, g) }
  let t = 0
  while (!C.full(s) && t < 600) { C.regrow(s, 10); t += 10 }
  assert.ok(t >= 60 && t <= 180, "full after " + t)
  assert.ok(!C.regrow(s, 10))
})

test("zero, NaN and reduced deltas or sizes never produce NaN", () => {
  const s = C.create("n")
  assert.ok(!C.jolt(s, NaN, 0.5, geo()) && !C.jolt(s, 1, 0.5, null) && !C.jolt(s, 1, 0.5, Object.assign(geo(), { scale: 0 })))
  C.jolt(s, 1, NaN, geo())
  for (const dt of [0, -1, NaN, undefined, 1e-9, 5]) C.advance(s, dt, geo())
  C.advance(s, 0.016)
  C.regrow(s, NaN)
  assert.ok(JSON.stringify(s).indexOf("null") < 0 && isFinite(C.mass(s)))
})

test("a shed cap draws lower, finite and bounded on both bar kinds and any scale", () => {
  for (const scale of [0.75, 1, 2]) for (const vertical of [true, false]) {
    const w = (vertical ? 40 : 160) * scale, h = (vertical ? 120 : 40) * scale
    const draw = s => W.snowCapPaths(w, h, 20 * scale, vertical, scale, "clock", s && s.fill, s && s.sway)
    assert.deepStrictEqual(draw(C.create("clock")), draw(null), "full is today's cap")
    const s = C.create("clock"), g = geo(scale)
    C.jolt(s, 1, 0.2, g)
    for (let i = 0; i < 20; i++) C.advance(s, 1 / 60, g)
    const p = draw(s)
    assert.notStrictEqual(p.body, draw(null).body)
    assert.ok(p.body && !/NaN|Infinity|undefined/.test(p.body + p.lip))
  }
})

process.exit(failed ? 1 : 0)
