// node tests/test-snow.js -- core/SnowModel.js: winter's snowfall physics.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const S = {}
vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../core/SnowModel.js"), "utf8").replace(/^\.pragma.*$/m, ""), S)
let failed = 0
function test(name, fn) { try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) } }

function world(o) {
  o = o || {}
  const w = S.create({ seed: o.seed || 7, running: o.running })
  S.setDrift(w, o.drift === undefined ? 14 : o.drift)
  S.resize(w, o.w || 1920, o.h || 1080)
  S.setAmount(w, o.amount === undefined ? 0.5 : o.amount)
  return w
}
function run(w, seconds, fps) {
  fps = fps || 60
  for (let i = 0; i < Math.round(seconds * fps); i++) S.advance(w, 1 / fps)
}
const where = w => JSON.stringify(w.flakes.map(f => [f.x, f.y, f.angle]))

test("count follows area and amount, up to 180", () => {
  assert.strictEqual(S.countFor(1920, 1080, 0.5), 90)
  assert.strictEqual(S.countFor(1920, 1080, 1), 180)
  assert.strictEqual(S.countFor(3840, 2160, 1), 180)
  assert.strictEqual(S.countFor(1920, 1080, 0), 0)
  assert.strictEqual(S.countFor(0, 1080, 1), 0)
  assert.strictEqual(world().flakes.length, 90)
})

test("same seed, same snow", () => {
  const a = world(), b = world()
  run(a, 3); run(b, 3)
  assert.strictEqual(where(a), where(b))
  assert.notStrictEqual(where(a), where(world({ seed: 8 })))
})

test("the first frame is already filled", () => {
  const w = world()
  assert.ok(w.flakes.some(f => f.y > 700) && w.flakes.some(f => f.y < 300))
  assert.ok(w.flakes.every(f => f.fade === 1 && f.y < 1080))
})

test("sizes 5..26, mostly mid; bigger falls faster", () => {
  const fl = world({ amount: 1 }).flakes
  assert.ok(fl.every(f => f.size >= 5 && f.size <= 26))
  const n = l => fl.filter(f => f.layer === l).length
  assert.ok(n(1) > n(0) && n(1) > n(2) && n(2) < 40)
  const mean = l => fl.filter(f => f.layer === l).reduce((s, f) => s + f.terminal, 0) / n(l)
  assert.ok(mean(0) < mean(1) && mean(1) < mean(2))
})

test("velocity settles at the terminal speed", () => {
  const w = world({ drift: 0, h: 100000 })
  const f = w.flakes[0]
  f.y = 0; f.vy = 0
  run(w, 5)
  assert.ok(f.vy > f.terminal * 0.75 && f.vy <= f.terminal * 1.01, f.vy + " of " + f.terminal)
})

test("independent of the frame rate", () => {
  const a = world({ drift: 0, h: 100000 }), b = world({ drift: 0, h: 100000 })
  run(a, 4, 30); run(b, 4, 144)
  a.flakes.forEach((f, i) => {
    const g = b.flakes[i]
    let dx = Math.abs(f.x - g.x)
    dx = Math.min(dx, Math.abs(dx - a.w - f.size * 2))
    assert.ok(dx < 3 && Math.abs(f.y - g.y) < 3, i + ": " + dx + ", " + (f.y - g.y))
  })
})

test("dt is clamped", () => {
  const a = world(), b = world()
  S.advance(a, 30); S.advance(b, S.MAX_DT)
  assert.strictEqual(where(a), where(b))
})

test("eases to a stop, holds, and resumes without a jump", () => {
  const w = world()
  run(w, 2)
  S.setRunning(w, false)
  run(w, S.EASE_DOWN + 0.05)
  assert.ok(!S.active(w))
  const held = where(w), t = w.t
  run(w, 60)
  assert.strictEqual(where(w), held)
  assert.strictEqual(w.t, t)
  S.setRunning(w, true)
  const y = w.flakes.map(f => f.y)
  S.advance(w, 1 / 60)
  w.flakes.forEach((f, i) => assert.ok(f.melt === -1 ? Math.abs(f.y - y[i]) < 0.2 : true))
  run(w, S.EASE_UP)
  assert.strictEqual(w.speed, 1)
})

test("started covered, it is filled and still", () => {
  const w = world({ running: false })
  assert.strictEqual(w.flakes.length, 90)
  assert.ok(!S.active(w))
  S.setAmount(w, 0.25)
  assert.strictEqual(w.flakes.length, 45)
})

test("amount changes add and remove gently, keeping the rest", () => {
  const w = world()
  const keep = w.flakes.slice(), ys = keep.map(f => f.y)
  S.setAmount(w, 1)
  assert.strictEqual(w.flakes.length, 180)
  assert.ok(keep.every((f, i) => w.flakes[i] === f && f.y === ys[i]))
  assert.ok(w.flakes.slice(90).every(f => f.fade === 0 && f.alpha === 0))
  run(w, 1)
  assert.ok(w.flakes.every(f => f.dying === false))
  S.setAmount(w, 0.5)
  assert.strictEqual(w.flakes.length, 180)
  run(w, 1)
  assert.strictEqual(w.flakes.length, 90)
  S.setAmount(w, 0)
  run(w, 1)
  assert.strictEqual(w.flakes.length, 0)
})

test("resize scales places rather than reseeding", () => {
  const w = world()
  const f = w.flakes[0], x = f.x, y = f.y
  S.resize(w, 960, 1080)
  assert.strictEqual(w.flakes[0], f)
  assert.ok(Math.abs(f.x - x / 2) < 1e-9 && f.y === y)
  assert.strictEqual(w.columns.length, Math.ceil(960 / S.COLUMN) + 1)
})

test("flakes land, melt and come back; the drift builds up to its cap", () => {
  const w = world({ amount: 1, h: 300 })
  const before = w.columns.reduce((s, h) => s + h, 0)
  let melted = false
  for (let i = 0; i < 600; i++) {
    run(w, 1, 30)
    melted = melted || w.flakes.some(f => f.melt > 0 && f.scale < 1)
    assert.ok(w.columns.every((h, c) => h <= w.limits[c] + 1e-9))
  }
  assert.ok(melted)
  assert.ok(w.columns.reduce((s, h) => s + h, 0) > before * 1.4)
  assert.strictEqual(w.flakes.length, S.countFor(1920, 300, 1))
  assert.ok(w.flakes.every(f => f.y < 300 && f.x >= -f.size && f.x <= 1920 + f.size))
})

test("no drift: flakes just leave at the bottom", () => {
  const w = world({ drift: 0, h: 200, amount: 1 })
  run(w, 30)
  assert.strictEqual(w.columns.length, 0)
  assert.strictEqual(S.driftPath(w, true), "")
  assert.ok(w.flakes.every(f => f.melt === -1 && f.y <= 200 + f.size + 2))
})

test("drift path", () => {
  const d = S.driftPath(world(), true)
  assert.ok(/^M 0 /.test(d) && / Z$/.test(d) && d.indexOf("NaN") < 0)
})

process.exit(failed ? 1 : 0)
