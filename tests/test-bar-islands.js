// node tests/test-bar-islands.js -- unit tests for core/BarIslands.js (a QML `.pragma library` file).
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/BarIslands.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.B = { capPad, vPadding, gap, sectionGap, titleSized, cellPad, cell, widgetIsland, sectionIsland, unifiedIsland, titleRoom, rect }", ctx)
const B = ctx.B
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
const plain = v => JSON.parse(JSON.stringify(v))
const eq = (a, b) => assert.deepStrictEqual(plain(a), plain(b))

test("islands off: padding, gaps and cells are the old ones", () => {
  assert.strictEqual(B.vPadding("", 0, 6, 5, 20), 20)
  assert.strictEqual(B.gap("", 4, 6, 12), 12)
  assert.strictEqual(B.sectionGap("", 12, 6, 0), 12)
  assert.strictEqual(B.cellPad("", 10, 40), 0)
  assert.strictEqual(B.cell("", 10, 40), 10)
  assert.strictEqual(B.titleSized(""), false)
})
test("padding: gap to the edge plus the cap or the widget padding", () => {
  assert.strictEqual(B.vPadding("unified", 8, 4, 5, 20), 13)
  assert.strictEqual(B.vPadding("sections", 8, 9, 5, 20), 17)
  assert.strictEqual(B.vPadding("widgets", 8, 4, 5, 20), 12)
})
test("gaps", () => {
  assert.strictEqual(B.gap("widgets", 6, 4, 12), 14)
  assert.strictEqual(B.gap("sections", 6, 4, 12), 12)
  assert.strictEqual(B.sectionGap("sections", 12, 5, 8), 18)
  assert.strictEqual(B.sectionGap("widgets", 14, 5, 8), 14)
  assert.strictEqual(B.sectionGap("unified", 12, 5, 8), 12)
})
test("only sections and widgets size the title", () => {
  assert.deepStrictEqual([B.titleSized("unified"), B.titleSized("sections"), B.titleSized("widgets")], [false, true, true])
})
test("widgets cell is at least inner long, item centred", () => {
  assert.strictEqual(B.cellPad("widgets", 20, 40), 10)
  assert.strictEqual(B.cell("widgets", 20, 40), 40)
  assert.strictEqual(B.cell("widgets", 60, 40), 60)
  assert.strictEqual(B.cellPad("sections", 20, 40), 0)
})
test("widget island: at least barWidth, pad at each end, centred", () => {
  eq(B.widgetIsland(100, 20, 48, 4, 1), { a: 86, l: 48 })
  eq(B.widgetIsland(100, 60, 48, 4, 1), { a: 96, l: 68 })
})
test("a folding island shrinks with its fold and has none at 0", () => {
  assert.strictEqual(B.widgetIsland(100, 0, 48, 4, 0), null)
  const h = B.widgetIsland(100, 10, 48, 4, 0.5)
  assert.ok(h.l > 0 && h.l < 48)
})
test("section island adds a cap at both ends", () => eq(B.sectionIsland(30, 100, 6), { a: 24, l: 112 }))
test("unified island spans the bar less the gaps", () => eq(B.unifiedIsland(1000, 8), { a: 8, l: 984 }))
test("title room never negative", () => {
  assert.strictEqual(B.titleRoom(500, 100, 10, 20, 0, 50, 40), 280)
  assert.strictEqual(B.titleRoom(100, 100, 10, 20, 0, 50, 40), 0)
})
test("rect on a column and a row", () => {
  eq(B.rect(true, 10, 30, 48), [0, 10, 48, 30])
  eq(B.rect(false, 10, 30, 48), [10, 0, 30, 48])
})
console.log(failed ? failed + " failed" : "all passed")
process.exit(failed ? 1 : 0)
