// node tests/test-editor.js -- core/EditorModel.js, the desktop popovers' rows
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const load = (file, names, ctx = {}) => {
  const src = fs.readFileSync(path.join(__dirname, "../core", file), "utf8").replace(/^\.pragma.*$/m, "")
  vm.runInNewContext(src + "\nthis.X = { " + names + " }", ctx)
  return ctx.X
}
const E = load("EditorModel.js", "lyricsRows, clockRows, widgetRows, snap, show, labelOf, positionLabel, placeBeside, POSITIONS")
const G = load("WidgetGrid.js", "TYPES, optionRows, optionValue, optionPatch")
const D = load("Defaults.js", "values, get")
const CM = load("ClockModel.js", "COOKIE_SHAPES, VALID_POSITIONS")
const TYPES = ["chips", "segments", "shapes", "swatches", "toggle", "slider", "stepper", "position", "text", "file", "head"]
let failed = 0
const test = (name, fn) => { try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) } }

const shapes = Object.keys(CM.COOKIE_SHAPES).map(k => ({ value: k, shape: CM.COOKIE_SHAPES[k] }))
for (const [name, base, rows] of [["lyrics", "background.desktopLyrics.", E.lyricsRows()], ["clock", "background.desktopClock.", E.clockRows(shapes)]])
  test(name + ": every row is known, has a default and offers it", () => {
    for (const r of rows) {
      assert.ok(TYPES.includes(r.type), r.type)
      if (!r.id) continue
      const v = D.get(D.values, base + r.id)
      assert.notStrictEqual(v, undefined, r.id)
      if (r.needs) assert.strictEqual(typeof D.get(D.values, base + r.needs), "boolean")
      if (r.when) assert.notStrictEqual(D.get(D.values, base + r.when.id), undefined)
      if (r.type === "toggle") assert.strictEqual(typeof v, "boolean", r.id)
      if (r.type === "slider") assert.ok(v >= r.from && v <= r.to, r.id)
      // A smooth clock's time has no colour until one is picked; 0 lines is the style's own count.
      if (r.options && v !== "" && !(r.id === "options.lineCount" && v === 0)) assert.ok(r.options.some(o => o.value === String(v)), r.id + " " + v)
    }
  })
test("a widget's rows: size and scale lead, toggles close, none lost", () => {
  for (const t of Object.keys(G.TYPES)) {
    const from = G.optionRows(t), rows = E.widgetRows(from)
    assert.strictEqual(rows.length, from.length)
    for (const r of rows) assert.ok(TYPES.includes(r.type), t + " " + r.type)
    if (G.TYPES[t].sizes.length) assert.strictEqual(rows[0].id + rows[1].id, "sizeModescale")
  }
  const user = E.widgetRows(G.optionRows("usercard"))
  assert.strictEqual(user[user.length - 1].id, "showActions")
  assert.ok(user.find(r => r.id === "outerShape").options.every(o => o.value !== ""))
})
test("positions are the clock's", () => {
  assert.deepStrictEqual([...E.POSITIONS].sort(), [...CM.VALID_POSITIONS].sort())
  assert.strictEqual(E.positionLabel("middle-center"), "Center")
  assert.strictEqual(E.positionLabel("top-left"), "Top Left")
})
test("snap and show", () => {
  assert.strictEqual(E.snap(857, 260, 1100, 20), 860)
  assert.strictEqual(E.snap(9, 0.6, 2.4, 0.05), 2.4)
  assert.strictEqual(E.snap(1.149, 0.6, 2.4, 0.05), 1.15)
  assert.strictEqual(E.show(0.54, "%"), "54%")
  assert.strictEqual(E.show(1, "\u00d7"), "1.00\u00d7")
  assert.strictEqual(E.show(858, " px"), "858 px")
})
test("a popover goes left, else right, else under or over, and stays inside", () => {
  const area = { left: 50, top: 10, right: 1900, bottom: 1060 }, at = c => E.placeBeside(c, 320, 400, area, 12)
  assert.deepStrictEqual({ ...at({ x: 1558, y: 504, w: 190, h: 190 }) }, { x: 1226, y: 504 })
  assert.deepStrictEqual({ ...at({ x: 95, y: 392, w: 850, h: 340 }) }, { x: 957, y: 392 })
  assert.deepStrictEqual({ ...at({ x: 60, y: 100, w: 1830, h: 200 }) }, { x: 815, y: 312 })
  assert.deepStrictEqual({ ...at({ x: 60, y: 700, w: 1830, h: 200 }) }, { x: 815, y: 288 })
  assert.strictEqual(at({ x: 1558, y: 900, w: 190, h: 190 }).y, 660)
})
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
