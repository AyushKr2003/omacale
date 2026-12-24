// node tests/test-widgets.js -- core/WidgetGrid.js: the desktop widgets'
// sizes, places, magnet and list.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const G = {}
vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../core/WidgetGrid.js"), "utf8").replace(/^\.pragma.*$/m, ""), G)
const same = (a, b) => assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b)
let failed = 0
function test(name, fn) { try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) } }
const area = { left: 60, top: 20, right: 1900, bottom: 1060 }
const list = [{ id: "weather", enabled: true }, { id: "pomodoro", enabled: true }, { id: "calendar", enabled: true }, { id: "unknown", enabled: true }]

test("types, sizes, shapes", () => {
  assert.strictEqual(G.typeOf({ id: "pomodoro" }), "timers")
  assert.strictEqual(G.typeOf({ id: "x", type: "weather" }), "weather")
  assert.ok(!G.known({ id: "unknown" }) && !G.known({ id: "toString" }) && !G.known(null))
  assert.strictEqual(G.sizeOf({ id: "calendar", sizeMode: "1x3" }), "1x1")
  assert.strictEqual(G.sizeOf({ id: "weather", sizeMode: "1x3" }), "1x3")
  assert.strictEqual(G.sizeOf({ id: "battery" }), "1x1")
  assert.strictEqual(G.sizeOf({ id: "battery", sizeMode: "1x2" }), "1x2")
  assert.strictEqual(G.sizeOf({ id: "battery", sizeMode: "1x3" }), "1x1")
  assert.strictEqual(G.sizeOf({ id: "countdown" }), "1x1")
  assert.strictEqual(G.sizeOf({ id: "countdown", sizeMode: "2x2" }), "2x2")
  assert.strictEqual(G.sizeOf({ id: "countdown", sizeMode: "2x1" }), "1x1")
  assert.strictEqual(G.sizeOf({ id: "resources" }), "2x1")
  assert.strictEqual(G.sizeOf({ id: "resources", sizeMode: "1x3" }), "1x3")
  assert.strictEqual(G.sizeOf({ id: "resources", sizeMode: "9x9" }), "2x1")
  assert.strictEqual(G.sizeOf({ id: "media" }), "1x2")
  assert.strictEqual(G.sizeOf({ id: "media", sizeMode: "1x1" }), "1x1")
  assert.strictEqual(G.sizeOf({ id: "media", sizeMode: "2x1" }), "1x2")
  assert.strictEqual(G.cols("1x3"), 3); assert.strictEqual(G.rows("2x2"), 2); assert.strictEqual(G.span(2), 340)
  assert.strictEqual(G.shapeOf({ id: "calendar" }), "cookie9")
  assert.strictEqual(G.shapeOf({ id: "battery" }), "pill")
  assert.strictEqual(G.shapeOf({ id: "countdown" }), "cookie9")
  assert.strictEqual(G.shapeOf({ id: "resources", sizeMode: "1x1" }), "sunny")
  assert.strictEqual(G.shapeOf({ id: "resources" }), "rounded")
  assert.strictEqual(G.shapeOf({ id: "media", sizeMode: "1x1" }), "cookie12")
  assert.strictEqual(G.shapeOf({ id: "media" }), "rounded")
  assert.strictEqual(G.shapeOf({ id: "calendar", options: { outerShape: "gem" } }), "gem")
  assert.strictEqual(G.shapeOf({ id: "calendar", sizeMode: "2x2", options: { outerShape: "gem" } }), "rounded")
  assert.strictEqual(G.itemScale(1.03), 1); assert.strictEqual(G.itemScale(9), 1.6); assert.strictEqual(G.itemScale(undefined), 1); assert.strictEqual(G.itemScale(1.22), 1.2)
})
test("they line up from the corner, unknown ones left out", () => {
  same(G.place(list, area, 2, "top-right", 1), { weather: { x: 1736, y: 20 }, pomodoro: { x: 1560, y: 20 }, calendar: { x: 1736, y: 196 } })
  same(G.place(list, area, 2, "bottom-left", 1), { weather: { x: 60, y: 896 }, pomodoro: { x: 236, y: 896 }, calendar: { x: 60, y: 720 } })
})
test("a moved one keeps its place, and the rest go round it", () => {
  const l = G.patched(list, "calendar", { x: 1700, y: 60 })
  const p = G.place(l, area, 2, "top-right", 1)
  same(p.calendar, { x: 1700, y: 60 })
  for (const k of ["weather", "pomodoro"]) assert.ok(p[k].x + 164 <= 1700 || p[k].y >= 60 + 164, k + JSON.stringify(p[k]))
})
test("nothing overlaps, at any size or scale", () => {
  for (const s of ["1x1", "1x2", "2x2"]) for (const z of [0.7, 1, 1.3, 1.6]) for (const corner of ["top-right", "bottom-left"]) for (const unit of [0.7, 1, 1.5]) {
    const l = list.map(e => Object.assign({}, e, { sizeMode: s, options: { scale: z } }))
    const p = Object.values(G.place(l, area, 2, corner, unit)), w = G.span(G.cols(s)) * z * unit, h = G.span(G.rows(s)) * z * unit
    const step = 176 * unit, cw = Math.ceil(G.cols(s) * z - 0.08), ch = Math.ceil(G.rows(s) * z - 0.08)
    if (Math.floor(1852 / step / cw) * Math.floor(1052 / step / ch) < 3) continue // no room for them all
    for (let i = 0; i < p.length; i++) for (let j = 0; j < i; j++)
      assert.ok(Math.abs(p[i].x - p[j].x) >= w - 1 || Math.abs(p[i].y - p[j].y) >= h - 1, [s, z, corner, unit, JSON.stringify(p)].join(" "))
  }
})
test("the magnet: edges, centre, neighbours, and Shift", () => {
  const r = (x, y) => ({ x, y, w: 164, h: 164 })
  same(G.snap(r(65, 300), [], area, 12, 7), { x: 60, y: 300, vline: 60, hline: null })
  same(G.snap(r(65, 300), [], area, 12, -1), { x: 65, y: 300, vline: null, hline: null })
  assert.strictEqual(G.snap(r(895, 300), [], area, 12, 7).x, 898)
  const n = [{ x: 500, y: 300, w: 164, h: 164 }]
  same(G.snap(r(679, 304), n, area, 12, 7), { x: 676, y: 300, vline: 670, hline: 300 })
  assert.strictEqual(G.snap(r(679, 700), n, area, 12, 7).x, 679)
  const out = G.snap(r(-500, 5000), n, area, 12, 7); assert.ok(out.x === 60 && out.y === 896)
})
test("the list is replaced, not changed", () => {
  const l = [{ id: "weather", enabled: true, options: { a: 1 } }]
  same(G.patched(l, "weather", { options: { scale: 1.2 } })[0].options, { a: 1, scale: 1.2 })
  same(G.patched(l, "weather", { options: { a: null } })[0].options, {})
  same(l[0].options, { a: 1 })
  same(G.toggled(list, "timers", false)[1], { id: "pomodoro", enabled: false })
  same(G.toggled([], "timers", true), [{ id: "timers", enabled: true }])
})
test("six weeks from a Monday", () => {
  const m = G.month(2026, 11, new Date(2026, 11, 24))
  assert.strictEqual(m.length, 42); same(m[0], { day: 30, inMonth: false, weekend: false, today: false })
  same(m.filter(d => d.today), [{ day: 24, inMonth: true, weekend: false, today: true }])
})
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
