// node tests/test-clock.js -- core/ClockModel.js
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/ClockModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = { Math, Number, String, isFinite }
vm.runInNewContext(src + "\nthis.M = { STYLES, VALID_POSITIONS, COOKIE_SHAPES, resolveStyle, resolveCookieShape, pad2, hourValue, hourDigits, meridian, hourAngle, minuteAngle, secondAngle, cookieNeedsSeconds, cookieDialMode, cookieDateMode, cookieHourHand, cookieMinuteHand, cookieSecondHand, stackedTime, smoothTime, ordinal, dayShortLower, formatDateShort, weightValue, invertRole, resolveRole, pixelLayout, clamp, hasCustomPos, presetPos, clampPos, clockPos }", ctx)
const M = ctx.M

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

test("unknown styles fall back to classic", () => {
  for (const s of M.STYLES) assert.strictEqual(M.resolveStyle(s), s)
  for (const s of ["", "frosted", "analog", null, undefined]) assert.strictEqual(M.resolveStyle(s), "classic")
})

test("cookie shape mapping covers supported shapes and falls back to cookie9", () => {
  assert.strictEqual(M.resolveCookieShape("Cookie9Sided"), "cookie9")
  assert.strictEqual(M.resolveCookieShape("SoftBurst"), "softBurst")
  assert.strictEqual(M.resolveCookieShape("Clover4Leaf"), "clover4")
  assert.strictEqual(M.resolveCookieShape("Circle"), "circle")
  assert.strictEqual(M.resolveCookieShape("MissingShape"), "cookie9")
})

test("hand angles match clock geometry (-90 at 12 o'clock)", () => {
  assert.strictEqual(M.hourAngle(0, 0), -90)
  assert.strictEqual(M.hourAngle(12, 0), -90)
  assert.strictEqual(M.hourAngle(3, 0), 0)
  assert.strictEqual(M.hourAngle(6, 30), 105)
  assert.strictEqual(M.minuteAngle(0), -90)
  assert.strictEqual(M.minuteAngle(15), 0)
  assert.strictEqual(M.minuteAngle(30), 90)
  assert.strictEqual(M.secondAngle(0), -90)
  assert.strictEqual(M.secondAngle(45), 180)
})

test("cookie hand and dial helpers match fork metrics", () => {
  assert.strictEqual(M.cookieNeedsSeconds("line"), true)
  assert.strictEqual(M.cookieNeedsSeconds("dot"), true)
  assert.strictEqual(M.cookieNeedsSeconds("both"), true)
  assert.strictEqual(M.cookieNeedsSeconds("hide"), false)
  assert.strictEqual(M.cookieHourHand("classic").width, 10)
  assert.strictEqual(M.cookieHourHand("hollow").fillAlpha, 0)
  assert.strictEqual(M.cookieMinuteHand("classic").tail, 15)
  assert.strictEqual(M.cookieMinuteHand("bold").width, 20)
  assert.strictEqual(M.cookieSecondHand("dot").showLine, false)
  assert.strictEqual(M.cookieSecondHand("both").showDot, true)
  assert.strictEqual(M.cookieDialMode("bogus"), "full")
  assert.strictEqual(M.cookieDateMode("bogus"), "bubble")
})

test("12/24 hour formatting matches stacked and smooth clocks", () => {
  const midnight = new Date(2026, 11, 24, 0, 5, 9)
  const afternoon = new Date(2026, 11, 24, 15, 42, 7)
  assert.strictEqual(M.hourDigits(0, false), "00")
  assert.strictEqual(M.hourDigits(0, true), "12")
  assert.strictEqual(M.hourDigits(15, true), "03")
  assert.strictEqual(M.meridian(11), "AM")
  assert.strictEqual(M.meridian(12), "PM")
  assert.strictEqual(M.stackedTime(midnight, false, false), "00:05")
  assert.strictEqual(M.stackedTime(midnight, true, true), "12:05:09")
  assert.strictEqual(M.stackedTime(afternoon, true, false), "03:42")
  assert.strictEqual(M.smoothTime(midnight, false, false), "00:05")
  assert.strictEqual(M.smoothTime(midnight, true, true), "12:05:09 AM")
  assert.strictEqual(M.smoothTime(afternoon, true, false), "3:42 PM")
})

test("ordinal and date strings", () => {
  assert.deepStrictEqual([1, 2, 3, 4, 11, 12, 13, 21, 22, 23, 24].map(M.ordinal),
    ["01st", "02nd", "03rd", "04th", "11th", "12th", "13th", "21st", "22nd", "23rd", "24th"])
  const d = new Date(2026, 11, 24, 12, 0)
  assert.strictEqual(M.dayShortLower(d), "thu")
  assert.strictEqual(M.formatDateShort(d), "Thu, Dec 24")
})

test("weight axes and colour role inversion", () => {
  assert.strictEqual(M.weightValue("light"), 300)
  assert.strictEqual(M.weightValue("regular"), 400)
  assert.strictEqual(M.weightValue("medium"), 500)
  assert.strictEqual(M.weightValue("bold"), 700)
  assert.strictEqual(M.resolveRole("", "primary", false), "primary")
  assert.strictEqual(M.resolveRole("", "primary", true), "primaryContainer")
  assert.strictEqual(M.resolveRole("", "onSurface", true), "inverseOnSurface")
  assert.strictEqual(M.resolveRole("inverseSurface", "primary", true), "surface")
  assert.strictEqual(M.resolveRole("unknown", "secondary", false), "secondary")
})

test("pixel layout geometry matches fork proportions", () => {
  const v24 = M.pixelLayout("vertical", false, false)
  assert.strictEqual(v24.baseWidth, 276)
  assert.strictEqual(v24.baseHeight, 252)
  assert.strictEqual(v24.pos.length, 4)
  assert.strictEqual(v24.pos[0].x, 0)
  assert.strictEqual(v24.pos[1].x, 276 * 0.30)

  const v12d = M.pixelLayout("vertical", true, true)
  assert.strictEqual(v12d.baseHeight, 296 + 36)

  const h24 = M.pixelLayout("horizontal", false, false)
  assert.strictEqual(h24.baseWidth, 420)
  assert.strictEqual(h24.baseHeight, 150)

  const h12d = M.pixelLayout("horizontal", true, true)
  assert.strictEqual(h12d.baseWidth, 496)
  assert.strictEqual(h12d.baseHeight, 150 + 34)
  assert.ok(h12d.colonX > h12d.pos[1].x && h12d.colonX < h12d.pos[2].x + h12d.tileW)
})

test("custom position detection ignores -1, null, undefined, empty and NaN", () => {
  assert.strictEqual(M.hasCustomPos(0, 0), true)
  assert.strictEqual(M.hasCustomPos(120, 340), true)
  assert.strictEqual(M.hasCustomPos(-1, 100), false)
  assert.strictEqual(M.hasCustomPos(100, -1), false)
  assert.strictEqual(M.hasCustomPos(-1, -1), false)
  assert.strictEqual(M.hasCustomPos(null, 0), false)
  assert.strictEqual(M.hasCustomPos(0, undefined), false)
  assert.strictEqual(M.hasCustomPos("", 10), false)
  assert.strictEqual(M.hasCustomPos(NaN, 10), false)
})

test("presetPos covers all 9 presets and bar edges", () => {
  const pos = (...a) => { const p = M.presetPos(...a); return { x: p.x, y: p.y } }
  assert.deepStrictEqual(pos("top-left", 1920, 1080, 200, 100, 24, "left", 50), { x: 74, y: 24 })
  assert.deepStrictEqual(pos("top-center", 1920, 1080, 200, 100, 24, "left", 50), { x: 885, y: 24 })
  assert.deepStrictEqual(pos("top-right", 1920, 1080, 200, 100, 24, "left", 50), { x: 1696, y: 24 })
  assert.deepStrictEqual(pos("middle-left", 1920, 1080, 200, 100, 24, "right", 50), { x: 24, y: 490 })
  assert.deepStrictEqual(pos("middle-center", 1920, 1080, 200, 100, 24, "right", 50), { x: 835, y: 490 })
  assert.deepStrictEqual(pos("middle-right", 1920, 1080, 200, 100, 24, "right", 50), { x: 1646, y: 490 })
  assert.deepStrictEqual(pos("bottom-left", 1920, 1080, 200, 100, 24, "top", 50), { x: 24, y: 956 })
  assert.deepStrictEqual(pos("bottom-center", 1920, 1080, 200, 100, 24, "bottom", 50), { x: 860, y: 906 })
  assert.deepStrictEqual(pos("bottom-right", 1920, 1080, 200, 100, 24, "bottom", 50), { x: 1696, y: 906 })
  assert.deepStrictEqual(pos("bogus", 1920, 1080, 200, 100, 24, "left", 0), { x: 1696, y: 956 })
})

test("clampPos and clockPos clamp saved spots onto smaller screens and after resize", () => {
  const area = { left: 60, top: 20, right: 1260, bottom: 700 }
  const cp = (...a) => { const p = M.clampPos(...a); return { x: p.x, y: p.y } }
  const clk = (...a) => { const p = M.clockPos(...a); return { x: p.x, y: p.y } }
  assert.deepStrictEqual(cp(0, 0, 200, 100, area), { x: 60, y: 20 })
  assert.deepStrictEqual(cp(1800, 1000, 200, 100, area), { x: 1060, y: 600 })
  // Saved spot fits at small scale, clamped when style/scale makes clock larger.
  assert.deepStrictEqual(clk(1000, 580, "top-left", 1280, 720, 200, 100, 24, "left", 50, area), { x: 1000, y: 580 })
  assert.deepStrictEqual(clk(1000, 580, "top-left", 1280, 720, 360, 200, 24, "left", 50, area), { x: 900, y: 500 })
  // Unset (-1, -1) uses preset and still clamps inside area.
  assert.deepStrictEqual(clk(-1, -1, "top-left", 1280, 720, 200, 100, 24, "left", 50, area), { x: 74, y: 24 })
  // Clock wider than area pins to left/top edge.
  assert.deepStrictEqual(cp(500, 500, 1500, 900, area), { x: 60, y: 20 })
  // Omitted area defaults to full screen.
  assert.deepStrictEqual(clk(1900, 1000, "top-left", 1280, 720, 200, 100, 24, "left", 0, null), { x: 1080, y: 620 })
})

console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
