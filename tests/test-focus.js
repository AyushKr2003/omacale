// node tests/test-focus.js -- core/FocusMath.js: the study ledger and the
// saved timer.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/FocusMath.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = { Date }
vm.runInNewContext(src + "\nthis.M = { key, shifted, added, secsOn, streak, clock, human, subjects, nextBreak, restored, heldDnd }", ctx)
const M = ctx.M
let failed = 0
function test(name, fn) { try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) } }
const today = new Date(2026, 11, 23, 22, 0), k = n => M.key(M.shifted(today, n))
const plain = x => JSON.parse(JSON.stringify(x))

test("time and sessions add to a day without touching the old object", () => {
  const a = {}, b = M.added(a, "2026-12-23", "", 5, 0), c = M.added(b, "2026-12-23", "Maths", 7, 1)
  assert.deepStrictEqual(a, {}); assert.strictEqual(M.secsOn(b, "2026-12-23"), 5)
  assert.deepStrictEqual(plain(c["2026-12-23"]), { focusSecs: 12, sessions: 1, restDay: false, subjects: { __none__: 5, Maths: 7 } })
})
test("a streak skips rest days, stops at a miss, and an unfinished today doesn't break it", () => {
  const d = { [k(-1)]: { focusSecs: 1800 }, [k(-2)]: { restDay: true }, [k(-3)]: { focusSecs: 9000 }, [k(-5)]: { focusSecs: 9000 } }
  assert.strictEqual(M.streak(d, today, 1800), 2)
  d[k(0)] = { focusSecs: 1800 }
  assert.strictEqual(M.streak(d, today, 1800), 3)
  assert.strictEqual(M.streak({}, today, 1800), 0)
})
test("clocks and durations", () => {
  assert.strictEqual(M.clock(1500), "25:00"); assert.strictEqual(M.clock(3661), "1:01:01"); assert.strictEqual(M.clock(-3), "00:00")
  assert.strictEqual(M.human(0), "0m"); assert.strictEqual(M.human(42), "42s"); assert.strictEqual(M.human(3900), "1h 05m")
})
test("subjects are trimmed, without blanks or repeats", () => assert.deepStrictEqual(plain(M.subjects("Maths, physics ,, maths,")), ["Maths", "physics"]))
test("the long break comes after enough sessions", () => {
  assert.strictEqual(M.nextBreak(3, 4), "shortBreak"); assert.strictEqual(M.nextBreak(4, 4), "longBreak")
})
const snap = (o, ageMs) => JSON.stringify(Object.assign({ version: 1, sessionActive: true, running: true, mode: "timer", phase: "focus", remaining: 600,
  phaseTotal: 1500, phaseTickSecs: 900, cycleCount: 1, subject: "Maths", savedAt: today.getTime() - ageMs }, o))
test("a timer comes back running after a quick restart, paused after a longer one", () => {
  assert.strictEqual(M.restored(snap({}, 5000), today).running, true)
  assert.strictEqual(M.restored(snap({}, 300000), today).running, false)
  assert.strictEqual(M.restored(snap({}, 300000), today).remaining, 600)
})
test("a stale, foreign or broken timer is dropped", () => {
  for (const raw of ["", "nope", "null", "[]", snap({ version: 2 }, 0), snap({ phase: "x" }, 0), snap({ mode: "x" }, 0), snap({ sessionActive: false }, 0), snap({}, 23 * 3600000)])
    assert.strictEqual(M.restored(raw, today), null, raw)
  assert.strictEqual(M.restored(snap({ remaining: "x", cycleCount: -4 }, 0), today).cycleCount, 0)
})
test("do not disturb left on by the timer is known even from a stale file", () => {
  assert.strictEqual(M.heldDnd(snap({ dndEngaged: true }, 23 * 3600000)), true); assert.strictEqual(M.heldDnd(""), false)
})
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
