// node tests/test-focus.js -- core/FocusMath.js: the study ledger and the
// saved timer.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/FocusMath.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = { Date }
vm.runInNewContext(src + "\nthis.M = { key, shifted, added, secsOn, streak, clock, human, subjects, nextBreak, restored, heldDnd, weekKeys, scopeKeys, totals, breakdown, moved, rested, dayState, bestStreak, heatmap, countdowns, daysUntil, byDate, used, pruned, appSecs, appCount }", ctx)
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
const D = (secs, o) => ({ focusSecs: secs, sessions: 1, subjects: {}, ...o })
test("weeks start on Monday, and scopes step from this week to everything", () => {
  assert.deepStrictEqual(plain(M.weekKeys(today)), [-2, -1, 0, 1, 2, 3, 4].map(k))   // a Wednesday
  assert.strictEqual(M.weekKeys(new Date(2026, 11, 27))[0], "2026-12-21")             // a Sunday
  assert.deepStrictEqual(plain(M.scopeKeys({}, 1, today)), [k(0)]); assert.deepStrictEqual(plain(M.scopeKeys({}, 7, today)), [k(-6)])
  assert.deepStrictEqual(plain(M.scopeKeys({ "2020-01-01": D(1), junk: 1 }, 8, today)), ["2020-01-01"])
})
test("totals and the breakdown by subject, odd names included", () => {
  const d = { a: D(50, { subjects: { Maths: 30, __proto__x: 1, constructor: 20 } }), b: D(10, { subjects: { Maths: 10, None: -3 } }), c: D(0) }
  assert.deepStrictEqual(plain(M.totals(d, ["a", "b", "c", "gone"])), { secs: 60, sessions: 3, active: 2 })
  assert.deepStrictEqual(plain(M.breakdown(d, ["a", "b"], 2)), [{ name: "Maths", secs: 40 }, { name: "constructor", secs: 20 }])
})
test("moving untagged time keeps the day's total and leaves the old object", () => {
  const d = { a: D(50, { subjects: { __none__: 30, Maths: 20 } }), b: D(5, { subjects: { __none__: 5 } }) }, m = M.moved(d, ["a"], "__none__", "Maths")
  assert.deepStrictEqual(plain(m.a.subjects), { Maths: 50 }); assert.strictEqual(m.a.focusSecs, 50)
  assert.strictEqual(m.b.subjects.__none__, 5); assert.strictEqual(d.a.subjects.__none__, 30)
})
test("rest days, day states and the best streak", () => {
  let d = { [k(-5)]: D(2000), [k(-4)]: D(2000), [k(-3)]: D(0, { restDay: true }), [k(-2)]: D(2000) }
  assert.strictEqual(M.bestStreak(d, today, 1800), 3); assert.strictEqual(M.bestStreak({}, today, 1800), 0)
  assert.strictEqual(M.streak(d, today, 1800), 0)
  assert.deepStrictEqual([-3, -2, -1, 0, 1].map(n => M.dayState(d, k(n), today, 1800)), ["rest", "done", "missed", "today", "future"])
  d = M.rested(d, k(0), true); assert.strictEqual(M.dayState(d, k(0), today, 1800), "rest"); assert.strictEqual(M.rested(d, k(0), false)[k(0)].restDay, false)
})
test("the heatmap ends this week, with months and levels", () => {
  const h = plain(M.heatmap({ [k(0)]: D(14400), [k(-1)]: D(7200), [k(-2)]: D(1800), [k(-3)]: D(5) }, today, 16, 1800, 14400)), all = h.flatMap(w => w.days)
  assert.strictEqual(all.length, 112); assert.strictEqual(all[111].key, k(4)); assert.ok(all[111].future)
  const lvl = n => all.find(x => x.key === k(n)).level
  assert.deepStrictEqual([0, -1, -2, -3, -4].map(lvl), [4, 3, 2, 1, 0])
  assert.deepStrictEqual(h.map(w => w.month).filter(m => m >= 0), [8, 9, 10, 11])
})
test("countdowns: checked, soonest first, those gone by last", () => {
  const c = (id, n) => ({ id, title: id, date: k(n) })
  assert.strictEqual(M.countdowns([null, {}, { id: "a", title: "x", date: "soon" }, c("b", 1)]).length, 1); assert.strictEqual(M.countdowns("x").length, 0)
  assert.deepStrictEqual(plain(M.byDate([c("p", -1), c("far", 40), c("old", -9), c("now", 0)], today).map(x => x.id)), ["now", "far", "p", "old"])
  assert.strictEqual(M.daysUntil("2027-01-02", today), 10)
})
test("screen time adds up by app and old days go", () => {
  let d = M.used({}, k(0), "foot", 5); d = M.used(d, k(0), "constructor", 2); d = M.used(d, k(0), "foot", 1); d = M.used(d, k(-31), "foot", 9)
  assert.strictEqual(M.appSecs(d, k(0)), 8); assert.strictEqual(M.appCount(d, k(0)), 2)
  assert.deepStrictEqual(plain(M.breakdown(d, [k(0)], 1, "apps")), [{ name: "foot", secs: 6 }])
  assert.deepStrictEqual(Object.keys(M.pruned(d, today, 30)), [k(0)])
})
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
