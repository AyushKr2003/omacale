// node tests/test-weather.js -- unit tests for core/WeatherMath.js.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/WeatherMath.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.M = { parts, formatHour, hourLabel, isMidnight, upcomingHours, summary, visibleRange, scaleRange, slots, maxOffset, curvePath }", ctx)
const M = ctx.M

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

const hr = (h, o = {}) => ({ time: "2026-12-24T" + String(h % 24).padStart(2, "0") + ":00", temp: 10, code: 0, day: 1, rain: 0, ...o })
const run = (n, f = () => ({})) => Array.from({ length: n }, (_, i) => hr(i, f(i)))
const T = t => Math.round(t) + "°", H = h => String(h).padStart(2, "0") + ":00"

test("time is read by its parts", () => {
  assert.deepStrictEqual({ ...M.parts("2026-03-29T02:00") }, { y: 2026, m: 3, d: 29, h: 2 })
  assert.strictEqual(M.parts("garbage"), null)
  assert.strictEqual(M.parts(undefined), null)
})

test("hours follow the clock format", () => {
  assert.strictEqual(M.formatHour(0, true), "12AM")
  assert.strictEqual(M.formatHour(12, true), "12PM")
  assert.strictEqual(M.formatHour(18, true), "6PM")
  assert.strictEqual(M.formatHour(7, false), "07:00")
})

test("labels: Now, the weekday at midnight, the hour", () => {
  const e = [hr(0), hr(5), { time: "2026-12-25T00:00" }]
  const day = (y, m, d) => `${y}-${m}-${d}`
  assert.strictEqual(M.hourLabel(e, 0, false, "Now", day), "Now")
  assert.strictEqual(M.hourLabel(e, 1, false, "Now", day), "05:00")
  assert.strictEqual(M.hourLabel(e, 2, false, "Now", day), "2026-12-25")
  assert.strictEqual(M.isMidnight(e, 0), false)
  assert.strictEqual(M.isMidnight(e, 2), true)
})

test("summary: rain ahead, high of the day", () => {
  const e = run(12, i => ({ rain: i >= 5 ? 70 : 5 }))
  assert.strictEqual(M.summary(e, "Clear", 24, true, T, H), "Clear now, rain from 05:00, high of 24°.")
})

test("summary: snow, dry, evening and wet start", () => {
  const snow = run(12, i => i === 3 ? { rain: 80, code: 73 } : {})
  assert.strictEqual(M.summary(snow, "Overcast", 2, true, T, H), "Overcast now, snow from 03:00, high of 2°.")
  assert.strictEqual(M.summary(run(12), "Clear", 20, true, T, H), "Clear now, staying dry, high of 20°.")
  const night = run(12, i => ({ temp: 8 - i % 3 }))
  assert.strictEqual(M.summary(night, "Clear", 20, false, T, H), "Clear now, staying dry, down to 6° overnight.")
  const wet = run(12, i => ({ code: i === 0 ? 63 : 3, rain: i < 4 ? 90 : 10 }))
  assert.strictEqual(M.summary(wet, "Rain", 9, true, T, H), "Rain now, easing around 04:00, high of 9°.")
  assert.strictEqual(M.summary(run(12, () => ({ code: 61, rain: 90 })), "Rain", 9, true, T, H), "Rain now, staying wet for hours, high of 9°.")
})

test("summary: null chance counts as dry; only 12 hours are read", () => {
  assert.strictEqual(M.summary(run(12, () => ({ rain: null })), "Clear", 20, true, T, H), "Clear now, staying dry, high of 20°.")
  const late = run(14, i => i === 13 ? { rain: 99 } : {})
  assert.ok(M.summary(late, "Clear", 20, true, T, H).includes("staying dry"))
})

test("summary: no data, no sentence", () => {
  assert.strictEqual(M.summary([], "Clear", 20, true, T, H), "")
  assert.strictEqual(M.summary(null, "Clear", 20, true, T, H), "")
  assert.strictEqual(M.summary(run(3), "", 20, true, T, H), "")
  assert.strictEqual(M.summary(run(3), "Clear", null, true, T, H), "")
})

test("visible range covers the dots whose centre is in view", () => {
  const t = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
  assert.deepStrictEqual({ ...M.visibleRange(t, 0, 4) }, { lo: 1, hi: 4 })
  assert.deepStrictEqual({ ...M.visibleRange(t, 2, 4) }, { lo: 3, hi: 6 })
  assert.deepStrictEqual({ ...M.visibleRange(t, 1.5, 4) }, { lo: 2, hi: 6 })
  assert.deepStrictEqual({ ...M.visibleRange(t, 9, 4) }, { lo: 10, hi: 10 })
  assert.deepStrictEqual({ ...M.visibleRange([], 0, 4) }, { lo: 0, hi: 0 })
})

test("scale range spans the pages around the view", () => {
  const t = Array.from({ length: 168 }, (_, i) => i)
  assert.deepStrictEqual({ ...M.scaleRange(t, 0, 12) }, { lo: 0, hi: 23 })
  assert.deepStrictEqual({ ...M.scaleRange(t, 60, 12) }, { lo: 48, hi: 83 })
  assert.deepStrictEqual({ ...M.scaleRange(t, 156, 12) }, { lo: 144, hi: 167 })
  assert.deepStrictEqual({ ...M.scaleRange([], 0, 12) }, { lo: 0, hi: 0 })
})

test("slots build only the columns near the viewport", () => {
  assert.deepStrictEqual({ ...M.slots(0, 12, 168) }, { first: 0, count: 15 })
  assert.deepStrictEqual({ ...M.slots(60, 12, 168) }, { first: 59, count: 15 })
  assert.deepStrictEqual({ ...M.slots(156, 12, 168) }, { first: 155, count: 13 })
  assert.deepStrictEqual({ ...M.slots(0, 12, 0) }, { first: 0, count: 0 })
  assert.strictEqual(M.maxOffset(168, 12), 156)
  assert.strictEqual(M.maxOffset(5, 12), 0)
})

test("curve path", () => {
  const x = i => i * 10, y = t => 100 - t
  assert.strictEqual(M.curvePath([10, 20], 0, 1, x, y), "")
  assert.strictEqual(M.curvePath([10, 20], 0, 2, x, y), "M 0 90 C 5 90, 5 80, 10 80")
  assert.strictEqual(M.curvePath([10, 20, 30], 1, 2, x, y), "M 10 80 C 15 80, 15 70, 20 70")
})

test("upcomingHours skips past hours in the location's timezone", () => {
  const e = [
    { time: "2026-12-25T20:00", temp: 1 },
    { time: "2026-12-25T21:00", temp: 2 },
    { time: "2026-12-25T22:00", temp: 3 },
    { time: "2026-12-26T00:00", temp: 4 }
  ]
  // 2026-12-25T16:15Z is 21:45 in UTC+5:30 (+19800s): 20:00 is past, 21:00 is Now.
  const istNow = Date.UTC(2026, 11, 25, 16, 15)
  assert.deepStrictEqual([...M.upcomingHours(e, istNow, 19800, "").map(x => x.temp)], [2, 3, 4])
  // Same UTC instant in UTC-5 (-18000s) is 11:15: all entries are upcoming.
  assert.deepStrictEqual([...M.upcomingHours(e, istNow, -18000, "").map(x => x.temp)], [1, 2, 3, 4])
  // Crossing midnight in the location's timezone (2026-12-25T18:30Z = 2026-12-26T00:00+05:30).
  const istMidnight = Date.UTC(2026, 11, 25, 18, 30)
  assert.deepStrictEqual([...M.upcomingHours(e, istMidnight, 19800, "").map(x => x.temp)], [4])
  // Fallback to current.time when offset is missing.
  assert.deepStrictEqual([...M.upcomingHours(e, istNow, null, "2026-12-25T22:45").map(x => x.temp)], [3, 4])
  // Neither offset nor fallback time: keep valid entries as-is, drop malformed ones.
  const mixed = [{ time: "bad", temp: 9 }].concat(e)
  assert.deepStrictEqual([...M.upcomingHours(mixed, NaN, null, "").map(x => x.temp)], [1, 2, 3, 4])
  assert.deepStrictEqual([...M.upcomingHours([], istNow, 0, "")], [])
  assert.deepStrictEqual([...M.upcomingHours(null, istNow, 0, "")], [])
})

if (failed) { console.log(failed + " failed"); process.exit(1) }
console.log("all passed")
