// node tests/test-visualiser.js -- core/VisualiserModel.js: the desktop visualiser's motion.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/VisualiserModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.M = { create, advance, monstercat, reach, styleFloats, styleOf, edgeOf, wakes, block }", ctx)
const M = ctx.M, plain = v => JSON.parse(JSON.stringify(v))
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
const O = { sensitivity: 1, attackMs: 45, decayMs: 220, beatReactivity: 0.5, idleMode: "ambient", idleTimeout: 3 }
const run = (s, v, sec, o) => { for (let i = 0; i < sec * 60; i++) M.advance(s, v, 1 / 60, Object.assign({}, O, o)) }

test("a bar rises faster than it falls", () => {
  const s = M.create()
  run(s, [0.5], 0.05); const up = s.value[0] / Math.pow(0.5, 0.92)
  run(s, [0.5], 1); const top = s.value[0]
  run(s, [0], 0.05)
  assert.ok(up > 0.9, "up " + up); assert.ok(s.value[0] > top * 0.4)
})
test("the peak is held, then falls to the bar", () => {
  const s = M.create()
  run(s, [0.8], 0.5); const p = s.peak[0]
  run(s, [0], 0.15); assert.strictEqual(s.peak[0], p)
  run(s, [0], 2); assert.strictEqual(s.peak[0], 0)
})
test("monstercat spreads a lone bar both ways", () => {
  assert.deepStrictEqual(plain(M.monstercat([0, 0, 9, 0, 0])), [4, 6, 9, 6, 4])
})
test("a bass jump is a beat; with no reactivity there is none", () => {
  const a = M.create(), b = M.create(), loud = [0.9, 0.9, 0.9, 0.9, 0.1]
  M.advance(a, loud, 1 / 60, O); M.advance(b, loud, 1 / 60, Object.assign({}, O, { beatReactivity: 0 }))
  assert.ok(a.beat > 0.3); assert.strictEqual(b.beat, 0)
})
test("silence: ambient drifts on, flat stops, fade goes and wakes", () => {
  const a = M.create(), f = M.create(), g = M.create()
  run(a, [0, 0], 6); assert.strictEqual(a.settled, false); assert.strictEqual(a.idle, 1)
  run(f, [0.5, 0], 1, { idleMode: "flat" }); run(f, [0, 0], 6, { idleMode: "flat" }); assert.strictEqual(f.settled, true)
  run(g, [0.5, 0], 1, { idleMode: "fade" }); run(g, [0, 0], 12, { idleMode: "fade" })
  assert.ok(g.settled && g.fadedOut && g.fade === 0)
  assert.strictEqual(M.wakes(g, [0.01]), false); assert.strictEqual(M.wakes(g, [0.3]), true)
})
test("the window is only as tall as what is drawn", () => {
  assert.strictEqual(M.reach("bars", "bottom", 0.4, 1000), 436)
  assert.strictEqual(M.reach("aurora", "bottom", 0.4, 1000), 400)
  assert.strictEqual(M.reach("glow", "bottom", 0.4, 1000), 1000)
  assert.strictEqual(M.reach("bars", "left", 0.4, 1000), 1000)
})
test("unknown names and options fall back", () => {
  assert.strictEqual(M.styleOf("nope"), "aurora"); assert.strictEqual(M.edgeOf("nope"), 0)
  assert.deepStrictEqual(plain(M.styleFloats("bars", { peakCaps: false })), [0, 0, 0, 0])
  assert.deepStrictEqual(plain(M.styleFloats("wave", { waveLayers: 9 })), [3, 0.45, 2.5, 0])
  assert.strictEqual(M.block([1, 2], 0).length, 16)
})
test("the preview moves with nothing playing, and sound takes over", () => {
  const o = { sensitivity: 1, attackMs: 45, decayMs: 220, beatReactivity: 0.5, idleMode: "settle", idleTimeout: 0.1 }
  const s = M.create(), none = Array(20).fill(0)
  for (let i = 0; i < 90; i++) M.advance(s, none, 1 / 60, o, true)
  assert.ok(Math.max(...s.value) > 0.2 && !s.settled && s.idle === 0 && s.fade === 1)
  const before = s.value.slice()
  M.advance(s, none, 1 / 60, o, true)
  assert.ok(s.value.some((v, i) => Math.abs(v - before[i]) > 1e-4))
  for (let i = 0; i < 200; i++) M.advance(s, Array(20).fill(0.9), 1 / 60, o, true)
  assert.ok(s.value.every(v => v > 0.85))
  // Without it, silence comes to rest.
  const q = M.create()
  for (let i = 0; i < 90; i++) M.advance(q, none, 1 / 60, o)
  assert.ok(q.settled && Math.max(...q.value) === 0)
})
if (failed) process.exit(1)
