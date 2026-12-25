// node tests/test-dino.js -- core/DinoModel.js: the empty sidebar's game.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/DinoModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.M = { create, start, jump, duck, codeKey, hits, step, obstacle, CODE, DINO_X, MAX_SPEED }", ctx)
const M = ctx.M
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
const DT = 1 / 60
const playing = () => { const g = M.create(); M.jump(g); return g }
const at = (type, lift) => ({ type, x: M.DINO_X, lift, w: type === "bird" ? 46 : 25, h: type === "bird" ? 40 : 52 })
// Seeded, so a failure repeats.
const seeded = n => () => (n = (n * 16807) % 2147483647) / 2147483647

test("nothing moves until it starts; the first jump only starts it", () => {
  const g = M.create()
  M.step(g, DT, 380, Math.random)
  assert.strictEqual(g.scoreTime, 0)
  M.jump(g)
  assert.strictEqual(g.state, "playing")
  assert.strictEqual(g.alt, 0)
})
test("a jump rises about 90px, lands within 0.7s, and can't be doubled", () => {
  const g = playing()
  g.nextSpawn = 99
  M.jump(g)
  let peak = 0, t = 0
  while ((g.alt > 0 || g.vy > 0) && t < 2) {
    M.step(g, DT, 380, Math.random)
    if (g.alt > 30) { const v = g.vy; M.jump(g); assert.strictEqual(g.vy, v) }
    peak = Math.max(peak, g.alt); t += DT
  }
  assert.ok(peak > 75 && peak < 95, "peak " + peak)
  assert.ok(t < 0.7, "landed after " + t)
})
test("birds: high runs under, middle needs a duck, low hits either way", () => {
  const g = playing()
  assert.ok(!M.hits(g, at("bird", 45)))
  assert.ok(M.hits(g, at("bird", 25)))
  assert.ok(M.hits(g, at("bird", 0)))
  M.duck(g, true)
  assert.ok(!M.hits(g, at("bird", 25)))
  assert.ok(M.hits(g, at("bird", 0)))
  assert.ok(M.hits(g, at("cactus", 0)))
  g.alt = 70
  assert.ok(!M.hits(g, at("cactus", 0)))
})
test("a crash ends it, keeps the high score, and a restart is fresh", () => {
  const g = playing()
  g.score = 42
  g.obstacles = [at("cactus", 0)]
  M.step(g, DT, 380, Math.random)
  assert.strictEqual(g.state, "over")
  assert.strictEqual(g.high, 42)
  M.jump(g)
  assert.strictEqual(g.state, "playing")
  assert.strictEqual(g.score, 0)
  assert.strictEqual(g.obstacles.length, 0)
  assert.strictEqual(g.high, 42)
})
test("obstacles never exceed the four that are drawn, and speed is capped", () => {
  const g = playing(), r = seeded(7)
  g.ghost = true
  for (const width of [288, 380, 600]) {
    for (let i = 0; i < 60 * 150; i++) {
      M.step(g, DT, width, r)
      assert.ok(g.obstacles.length <= 4, width + "px: " + g.obstacles.length)
      assert.ok(g.speed <= M.MAX_SPEED)
    }
  }
})
test("the hidden code works after a crash only", () => {
  const g = playing()
  assert.ok(!M.codeKey(g, "up"))
  g.state = "over"
  for (const k of M.CODE) assert.ok(M.codeKey(g, k))
  assert.ok(g.ghost)
})
process.exit(failed ? 1 : 0)
