// node tests/test-list-order.js -- core/ListOrder.js: the order, the switches
// and the removed ids behind Settings' list editors.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/ListOrder.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.L = { order, listed, spare, moved, reordered, without }", ctx)
const L = ctx.L
const j = x => JSON.parse(JSON.stringify(x))
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
const IDS = ["a", "b", "c", "d"]

test("an empty order is the default one, a broken one is repaired", () => {
  assert.deepStrictEqual(j(L.order([], IDS)), IDS)
  assert.deepStrictEqual(j(L.order(null, IDS)), IDS)
  assert.deepStrictEqual(j(L.order(["c", "x", "c", "a"], IDS)), ["c", "a", "b", "d"])
})
test("the list leaves out the removed, but never one that is on", () => {
  assert.deepStrictEqual(j(L.listed(["d", "a"], ["b"], IDS, {})), ["d", "a", "c"])
  assert.deepStrictEqual(j(L.listed([], ["b", "c"], IDS, { b: true, c: false })), ["a", "b", "d"])
  assert.deepStrictEqual(j(L.spare(["b", "c"], IDS, { b: true, c: false })), ["c"])
  assert.deepStrictEqual(j(L.spare([], IDS, {})), [])
})
test("a dropped item moves the others along, and nothing moves out of range", () => {
  assert.deepStrictEqual(j(L.moved(IDS, 0, 2)), ["b", "c", "a", "d"])
  assert.deepStrictEqual(j(L.moved(IDS, 3, 0)), ["d", "a", "b", "c"])
  assert.deepStrictEqual(j(L.moved(IDS, 0, 9)), IDS)
  assert.deepStrictEqual(j(L.moved(IDS, -1, 1)), IDS)
})
test("a new order of the list keeps the ones off it", () => {
  assert.deepStrictEqual(j(L.reordered([], IDS, ["d", "a"])), ["d", "a", "b", "c"])
  assert.deepStrictEqual(j(L.without(["a", "b"], "a")), ["b"])
})
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
