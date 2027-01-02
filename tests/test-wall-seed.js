// node tests/test-wall-seed.js -- unit tests for core/WallSeed.js, the seed
// colour taken from the wallpaper.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/WallSeed.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.M = { fromPixels, toLab }", ctx)
const M = ctx.M
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
// [[r, g, b, count, alpha = 255], ...] -> RGBA bytes
const px = list => list.flatMap(([r, g, b, n, a = 255]) => Array(n).fill([r, g, b, a]).flat())
const hue = hex => {
  const l = M.toLab(...[1, 3, 5].map(i => parseInt(hex.slice(i, i + 2), 16)))
  return (Math.atan2(l[2], l[1]) * 180 / Math.PI + 360) % 360
}
const near = (hex, rgb) => {
  const d = Math.abs(hue(hex) - hue("#" + rgb.map(v => v.toString(16).padStart(2, "0")).join("")))
  assert.ok(Math.min(d, 360 - d) < 15, hex + " is not near " + rgb)
}

test("one colour is its own seed", () => assert.strictEqual(M.fromPixels(px([[32, 96, 192, 500]])), "#2060c0"))
test("a blue coast is blue, an orange sunset orange", () => {
  near(M.fromPixels(px([[40, 110, 190, 600], [225, 215, 190, 300], [30, 40, 50, 300]])), [40, 110, 190])
  near(M.fromPixels(px([[230, 120, 40, 500], [60, 30, 40, 500], [250, 200, 120, 200]])), [230, 120, 40])
})
test("the same picture gives the same seed", () => {
  const p = px([[200, 40, 60, 300], [40, 200, 60, 300], [40, 60, 200, 300]])
  assert.strictEqual(M.fromPixels(p), M.fromPixels(p))
})
test("a grey, empty or transparent picture has none", () => {
  assert.strictEqual(M.fromPixels(px([[20, 20, 20, 400], [128, 128, 128, 400], [240, 240, 240, 400]])), "")
  assert.strictEqual(M.fromPixels([]), "")
  assert.strictEqual(M.fromPixels(px([[255, 0, 0, 400, 0]])), "")
})
test("a speck of colour doesn't win over the picture", () =>
  near(M.fromPixels(px([[60, 100, 140, 1000], [255, 0, 0, 5]])), [60, 100, 140]))
test("colour wins over a larger grey", () =>
  near(M.fromPixels(px([[128, 128, 128, 800], [30, 160, 90, 200]])), [30, 160, 90]))

console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
