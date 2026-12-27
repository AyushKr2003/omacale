// node tests/test-winter.js -- pure geometry tests for core/WinterModel.js.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/WinterModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const W = vm.runInNewContext(src + "\n;({ snowCapPaths, createHat, hatKick, hatStep, hatReset, createSpin, spinKick, spinStep, spinStop })", { Math, isFinite, Array, String, Number })

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

function parseCoords(d) {
  const re = /([MLCQZ])([^MLCQZ]*)/g
  const pts = []
  let m
  while ((m = re.exec(d)) !== null) {
    const cmd = m[1]
    if (cmd === "Z") continue
    const nums = m[2].trim().split(/[\s,]+/).filter(Boolean).map(Number)
    assert.ok(nums.every(n => isFinite(n)), "non-finite number in path: " + m[0])
    assert.strictEqual(nums.length % 2, 0, "odd coord count in " + m[0])
    for (let i = 0; i < nums.length; i += 2) pts.push([nums[i], nums[i + 1]])
  }
  return pts
}

test("snowCapPaths is deterministic and varies with seed", () => {
  const a1 = W.snowCapPaths(40, 120, 20, true, 1, "workspaces")
  const a2 = W.snowCapPaths(40, 120, 20, true, 1, "workspaces")
  const b = W.snowCapPaths(40, 120, 20, true, 1, "clock")
  assert.deepStrictEqual(a1, a2)
  assert.ok(a1.body.length > 0 && a1.lip.length > 0)
  assert.notStrictEqual(a1.body, b.body)
})

test("snowCapPaths returns empty for zero, negative, NaN or tiny sizes", () => {
  const isEmpty = p => assert.strictEqual(p.body, "") || assert.strictEqual(p.lip, "")
  isEmpty(W.snowCapPaths(0, 100, 20, true, 1, "a"))
  isEmpty(W.snowCapPaths(40, 0, 20, true, 1, "a"))
  isEmpty(W.snowCapPaths(5, 100, 2.5, true, 1, "a"))
  isEmpty(W.snowCapPaths(10, 40, 5, false, 1, "a"))
  isEmpty(W.snowCapPaths(40, 5, 2.5, false, 1, "a"))
  isEmpty(W.snowCapPaths(NaN, 100, 20, true, 1, "a"))
  isEmpty(W.snowCapPaths(40, 100, 20, true, 0, "a"))
  isEmpty(W.snowCapPaths(12, 100, 6, true, 2, "a"))
})

test("vertical snow cap does not depend on height and stays in bounds", () => {
  for (const scale of [0.75, 1, 1.5, 2]) {
    const w = 40 * scale
    const r = w / 2
    const p1 = W.snowCapPaths(w, 60 * scale, r, true, scale, "ws")
    const p2 = W.snowCapPaths(w, 320 * scale, r, true, scale, "ws")
    assert.deepStrictEqual(p1, p2, "vertical path must not depend on height at scale " + scale)
    const bodyPts = parseCoords(p1.body)
    const lipPts = parseCoords(p1.lip)
    assert.ok(bodyPts.length > 8 && lipPts.length > 4)
    for (const [x, y] of bodyPts.concat(lipPts)) {
      assert.ok(x >= -0.01 && x <= w + 0.01, "x out of bounds: " + x + " vs " + w)
      assert.ok(y >= -1.55 * scale, "cap rises too far above top: " + y)
      assert.ok(y <= r + 5.1 * scale, "cap drops too far: " + y)
    }
    // At the crown centre (x ≈ w/2), lower outline depth stays <= 5 * scale.
    const centerLow = bodyPts.filter(([x, y]) => Math.abs(x - w / 2) < 1.5 * scale && y > 0)
    assert.ok(centerLow.length > 0)
    for (const [, y] of centerLow) {
      assert.ok(y <= 5.0 * scale + 0.05, "center depth exceeds 5*scale: " + y + " > " + 5 * scale)
    }
  }
})

test("horizontal snow cap stays in bounds and scales with uiScale", () => {
  for (const scale of [0.75, 1, 1.5, 2]) {
    const w = 220 * scale, h = 40 * scale, r = h / 2
    const p = W.snowCapPaths(w, h, r, false, scale, "status:audio,network")
    assert.ok(p.body.length > 0 && p.lip.length > 0)
    const bodyPts = parseCoords(p.body)
    const lipPts = parseCoords(p.lip)
    for (const [x, y] of bodyPts.concat(lipPts)) {
      assert.ok(x >= -0.01 && x <= w + 0.01, "x out of bounds: " + x)
      assert.ok(y >= -1.55 * scale, "cap rises too far above top: " + y)
      assert.ok(y <= Math.min(h * 0.25, 9.5 * scale), "cap/icicle reaches too low: " + y)
    }
  }
})

console.log(failed ? `${failed} failed` : "all passed")
// Seconds until the model rests, or Infinity.
function rest(step, m, fps, each) {
  for (let i = 1; i <= fps * 4; i++) {
    const moving = step(m, 1 / fps)
    if (each) each(m)
    if (!moving) return i / fps
  }
  return Infinity
}

test("hat swings within 9 and 22 degrees, the pompom lagging, and rests at zero", () => {
  for (const fps of [20, 60, 144]) for (const k of [-1, 0.35, 1]) {
    const h = W.createHat()
    assert.ok(!W.hatStep(h, 0.016), "still until kicked")
    W.hatKick(h, k)
    let hat = 0, pom = 0
    const t = rest(W.hatStep, h, fps, m => {
      hat = Math.max(hat, Math.abs(m.hat)); pom = Math.max(pom, Math.abs(m.pom))
      assert.ok(Math.abs(m.hat) <= 9 && Math.abs(m.pom) <= 22)
    })
    assert.ok(t <= 2.05, "rested after " + t)
    assert.ok(hat > 0.5 && pom > 0.5)
    assert.ok(h.hat === 0 && h.pom === 0 && h.hatV === 0 && h.pomV === 0)
  }
})

test("hat survives hammering and odd deltas", () => {
  const h = W.createHat()
  for (let i = 0; i < 400; i++) { W.hatKick(h, i % 2 ? 1 : -1); W.hatStep(h, [0, -1, NaN, 0.008, 3][i % 5]) }
  W.hatKick(h, NaN)
  assert.ok([h.hat, h.pom, h.hatV, h.pomV].every(isFinite))
  assert.ok(rest(W.hatStep, h, 60) <= 2.05)
})

test("snowflake spins the way it travelled, further for longer jumps, to rest as drawn", () => {
  const turn = (steps, fps) => {
    const s = W.createSpin()
    W.spinKick(s, steps)
    const target = s.target
    let last = 0, far = 0
    const t = rest(W.spinStep, s, fps || 60, m => {
      if (m.moving) { assert.ok((m.angle - last) * Math.sign(steps) >= 0, "turns back"); last = m.angle }
    })
    assert.ok(t <= 2.05, "rested after " + t)
    assert.ok(target % 90 === 0 && s.angle === 0)
    return target
  }
  assert.strictEqual(turn(1), 180)
  assert.strictEqual(turn(-1), -180)
  assert.strictEqual(turn(3), 360)
  assert.strictEqual(turn(9), 540)
  assert.strictEqual(turn(-9, 24), -540)
  const s = W.createSpin()
  W.spinKick(s, 0)
  assert.ok(!s.moving)
})

test("snowflake never has more than 1.5 turns to go, and odd deltas are harmless", () => {
  const s = W.createSpin()
  for (let i = 0; i < 50; i++) { W.spinKick(s, 9); W.spinStep(s, 0.001); assert.ok(s.target - s.angle <= 540) }
  W.spinStep(s, NaN); W.spinStep(s, 0); W.spinStep(s, -2)
  assert.ok(isFinite(s.angle))
  W.spinStop(s)
  assert.ok(!s.moving && s.angle === 0)
})

process.exit(failed ? 1 : 0)
