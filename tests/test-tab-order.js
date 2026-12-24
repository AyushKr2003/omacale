// node tests/test-tab-order.js -- core/TabOrder.js: dashboard tab ordering,
// repair, fallback when everything is off, and moving up/down.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/TabOrder.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.M = { IDS, DEFAULTS, order, enabled, moved }", ctx)
const M = ctx.M
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
const j = x => JSON.parse(JSON.stringify(x))

test("default order matches Defaults.js", () => {
  const defSrc = fs.readFileSync(path.join(__dirname, "../core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, "")
  const dCtx = {}
  vm.runInNewContext(defSrc + "\nthis.D = values", dCtx)
  assert.deepStrictEqual(j(M.IDS), j(dCtx.D.dashboard.tabOrder))
  assert.deepStrictEqual(j(M.DEFAULTS), j(dCtx.D.dashboard.tabs))
})
test("order drops unknown ids and repeats, appends missing in default order", () => {
  assert.deepStrictEqual(j(M.order(["notes", "bogus", "notes", "weather"])), ["notes", "weather", "dashboard", "media", "performance", "focus"])
  assert.deepStrictEqual(j(M.order([])), j(M.IDS))
  assert.deepStrictEqual(j(M.order(null)), j(M.IDS))
  assert.deepStrictEqual(j(M.order(undefined)), j(M.IDS))
})
test("enabled filters by toggles in repaired order", () => {
  const t = { dashboard: true, media: false, performance: true, weather: true, focus: true, notes: false }
  assert.deepStrictEqual(j(M.enabled(["focus", "weather", "bogus", "dashboard"], t)), ["focus", "weather", "dashboard", "performance"])
})
test("enabled always returns at least one tab", () => {
  const none = { dashboard: false, media: false, performance: false, weather: false, focus: false, notes: false }
  assert.deepStrictEqual(j(M.enabled(M.IDS, none)), ["dashboard"])
  assert.deepStrictEqual(j(M.enabled(["notes", "media"], {})), ["dashboard"])
})
test("moving swaps with the neighbour and stops at the ends", () => {
  assert.deepStrictEqual(j(M.moved(M.IDS, "media", -1)).slice(0, 2), ["media", "dashboard"])
  assert.deepStrictEqual(j(M.moved(M.IDS, "dashboard", -1)), j(M.IDS))
  assert.deepStrictEqual(j(M.moved(M.IDS, "notes", 1)), j(M.IDS))
  assert.deepStrictEqual(j(M.moved(["weather", "bogus", "notes"], "weather", 1)).slice(0, 2), ["notes", "weather"])
  assert.deepStrictEqual(j(M.moved(M.IDS, "missing", 1)), j(M.IDS))
})
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
