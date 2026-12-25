// node tests/test-lyrics.js -- core/LyricsModel.js (+ ClockModel.js placement reuse)
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")

const cmSrc = fs.readFileSync(path.join(__dirname, "../core/ClockModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const cmCtx = { Math, Number, String, isFinite }
vm.runInNewContext(cmSrc + "\nthis.CM = { VALID_POSITIONS, clockPos, presetPos, clampPos, hasCustomPos }", cmCtx)
const CM = cmCtx.CM

const lmSrc = fs.readFileSync(path.join(__dirname, "../core/LyricsModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const lmCtx = { Math, Number, String, isFinite }
vm.runInNewContext(lmSrc + "\nthis.LM = { STYLES, DEFAULT_POSITION, GAP_THRESHOLD, resolveStyle, styleSpec, resolveWeight, resolveAlignment, resolveWidth, resolveScale, resolveLineCount, resolvePosition, lyricsPos, boxHeight, buildGroupsVariant, wordProgress, buildDisplayLines, nextLineIn, findIndex, sweepProgress, dotsProgress, dotFill, visibleWindow, lineOpacity, inactiveScale, syncPosition }", lmCtx)
const LM = lmCtx.LM

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

test("style presets match fork defaults and unknown falls back to apple", () => {
  for (const s of LM.STYLES) assert.strictEqual(LM.resolveStyle(s), s)
  assert.strictEqual(LM.resolveStyle("frosted"), "apple")
  assert.strictEqual(LM.resolveStyle(""), "apple")
  assert.strictEqual(LM.styleSpec("apple").glowStrength, 0.40)
  assert.strictEqual(LM.styleSpec("neon").glowStrength, 0.85)
  assert.strictEqual(LM.styleSpec("minimal").glowStrength, 0.15)
  assert.strictEqual(LM.styleSpec("editorial").glowStrength, 0.0)
  assert.strictEqual(LM.resolveLineCount(0, "minimal"), 1)
  assert.strictEqual(LM.resolveLineCount(0, "apple"), 3)
  assert.strictEqual(LM.resolveLineCount(5, "minimal"), 5)
  assert.strictEqual(LM.resolveLineCount(4, "apple"), 3)
})

test("buildDisplayLines treats blank lines and long intros as real gaps", () => {
  const raw = [
    { time: 6.0, text: "First line" },
    { time: 10.0, text: "" },
    { time: 12.0, text: "   " },
    { time: 18.0, text: "Second line" },
    { time: 21.0, text: "" },
    { time: 23.0, text: "Third line" }
  ]
  const withDots = LM.buildDisplayLines(raw, true)
  assert.strictEqual(withDots.length, 5)
  assert.strictEqual(withDots[0].isInstrumental, true)
  assert.strictEqual(withDots[0].time, 0)
  assert.ok(Math.abs(withDots[0].endTime - 5.85) < 0.001)
  assert.strictEqual(withDots[1].text, "First line")
  assert.strictEqual(withDots[1].endTime, 10.0)
  assert.strictEqual(withDots[2].isInstrumental, true)
  assert.strictEqual(withDots[2].time, 10.0)
  assert.ok(Math.abs(withDots[2].endTime - 17.85) < 0.001)
  assert.strictEqual(withDots[3].text, "Second line")
  assert.strictEqual(withDots[3].endTime, 21.0) // short blank gap still ends Second line
  assert.strictEqual(withDots[4].text, "Third line")
  assert.strictEqual(withDots[4].endTime, 27.0)

  const noDots = LM.buildDisplayLines(raw, false)
  assert.strictEqual(noDots.length, 3)
  assert.strictEqual(noDots[0].endTime, 10.0)
  assert.strictEqual(noDots[1].endTime, 21.0)
  assert.strictEqual(noDots[2].text, "Third line")

  assert.strictEqual(LM.buildDisplayLines([{ time: 1.0, text: "" }], true).length, 0)
  assert.strictEqual(LM.buildDisplayLines([], true).length, 0)
})

test("buildDisplayLines skips intro dots when first line starts before threshold", () => {
  const raw = [{ time: 2.0, text: "Early line" }, { time: 5.0, text: "Next" }]
  const out = LM.buildDisplayLines(raw, true)
  assert.strictEqual(out.length, 2)
  assert.strictEqual(out[0].text, "Early line")
})

test("findIndex performs binary search with lead and guards empty", () => {
  const lines = LM.buildDisplayLines([
    { time: 5.0, text: "A" },
    { time: 10.0, text: "B" },
    { time: 15.0, text: "C" }
  ], false)
  assert.strictEqual(LM.findIndex([], 10), -1)
  assert.strictEqual(LM.findIndex(lines, 1.0), -1)
  assert.strictEqual(LM.findIndex(lines, 4.9), 0) // +0.15 lead
  assert.strictEqual(LM.findIndex(lines, 9.8), 0)
  assert.strictEqual(LM.findIndex(lines, 9.9), 1)
  assert.strictEqual(LM.findIndex(lines, 40.0), 2)
})

test("sweepProgress and dotFill clamp cleanly to [0, 1]", () => {
  const line = { time: 10, endTime: 14, text: "Glow" }
  assert.strictEqual(LM.sweepProgress(null, 12), 0)
  assert.strictEqual(LM.sweepProgress(line, 8), 0)
  assert.strictEqual(LM.sweepProgress(line, 10), 0)
  assert.strictEqual(LM.sweepProgress(line, 12), 0.5)
  assert.strictEqual(LM.sweepProgress(line, 16), 1)

  assert.strictEqual(LM.dotFill(0.0, 0), 0)
  assert.ok(Math.abs(LM.dotFill(1 / 6, 0) - 0.5) < 0.001)
  assert.strictEqual(LM.dotFill(0.5, 0), 1)
  assert.ok(Math.abs(LM.dotFill(0.5, 1) - 0.5) < 0.001)
  assert.strictEqual(LM.dotFill(0.5, 2), 0)
  assert.strictEqual(LM.dotFill(1.0, 2), 1)
})

test("visibleWindow handles 1, 3 and 5 lines and edges", () => {
  const w = (...a) => Object.assign({}, LM.visibleWindow(...a))
  assert.deepStrictEqual(w(0, -1, 3), { start: 0, end: -1, center: 0, half: 1, count: 3 })
  assert.deepStrictEqual(w(10, -1, 3), { start: 0, end: 1, center: 0, half: 1, count: 3 })
  assert.deepStrictEqual(w(10, 4, 1), { start: 4, end: 4, center: 4, half: 0, count: 1 })
  assert.deepStrictEqual(w(10, 4, 3), { start: 3, end: 5, center: 4, half: 1, count: 3 })
  assert.deepStrictEqual(w(10, 4, 5), { start: 2, end: 6, center: 4, half: 2, count: 5 })
  assert.deepStrictEqual(w(10, 9, 5), { start: 7, end: 9, center: 9, half: 2, count: 5 })
})

test("lineOpacity and inactiveScale reflect style presets", () => {
  assert.strictEqual(LM.lineOpacity(0, "apple", 3), 1)
  assert.strictEqual(LM.lineOpacity(-1, "apple", 3), 0.52)
  assert.strictEqual(LM.lineOpacity(1, "apple", 3), 0.68)
  assert.strictEqual(LM.lineOpacity(1, "minimal", 1), 0)
  assert.strictEqual(LM.lineOpacity(0, "minimal", 1), 1)
  assert.strictEqual(LM.lineOpacity(1, "editorial", 3), 0.56)
  assert.strictEqual(LM.inactiveScale(0, 20, 16), 1.0)
  assert.ok(LM.inactiveScale(1, 20, 16) < 1.0 && LM.inactiveScale(1, 20, 16) >= 0.74)
  assert.ok(LM.inactiveScale(2, 20, 16) < LM.inactiveScale(1, 20, 16))
})

test("stable boxHeight, width, scale, weight and alignment clamps", () => {
  assert.strictEqual(LM.resolveWidth(100), 260)
  assert.strictEqual(LM.resolveWidth(2000), 1100)
  assert.strictEqual(LM.resolveWidth(480), 480)
  assert.strictEqual(LM.resolveScale(0.2), 0.6)
  assert.strictEqual(LM.resolveScale(5.0), 2.4)
  assert.strictEqual(LM.resolveWeight("regular"), 400)
  assert.strictEqual(LM.resolveWeight("demibold"), 600)
  assert.strictEqual(LM.resolveWeight("black"), 900)
  assert.strictEqual(LM.resolveAlignment(0), 0)
  assert.strictEqual(LM.resolveAlignment(9), 1)
  assert.strictEqual(LM.boxHeight(1, 1.0, "apple"), 88)
  assert.strictEqual(LM.boxHeight(3, 1.0, "apple"), 230)
  assert.strictEqual(LM.boxHeight(5, 1.0, "apple"), 340)
  assert.strictEqual(LM.boxHeight(3, 1.5, "apple"), 345)
  assert.ok(LM.boxHeight(3, 1.0, "editorial") > LM.boxHeight(3, 1.0, "apple"))
})

test("lyricsPos reuses ClockModel placement and defaults to bottom-center", () => {
  const area = { left: 60, top: 20, right: 1860, bottom: 1060 }
  const p = (x, y, pos) => {
    const r = LM.lyricsPos(CM, x, y, pos, 1920, 1080, 480, 230, 32, "left", 50, area)
    return { x: r.x, y: r.y }
  }
  assert.deepStrictEqual(p(-1, -1, "bogus"), p(-1, -1, "bottom-center"))
  assert.deepStrictEqual(p(-1, -1, "bottom-center"), { x: 745, y: 818 })
  assert.deepStrictEqual(p(100, 200, "bottom-center"), { x: 100, y: 200 })
  assert.deepStrictEqual(p(1800, 990, "bottom-center"), { x: 1380, y: 830 })
})

test("syncPosition avoids jitter and snaps on pause or Game Mode", () => {
  const s = (...a) => Object.assign({}, LM.syncPosition(...a))
  assert.deepStrictEqual(s(12.5, 12.6, 12.0, false, false), { smooth: 12.5, lastRaw: 12.5 })
  assert.deepStrictEqual(s(12.5, 12.6, 12.0, true, true), { smooth: 12.5, lastRaw: 12.5 })
  // Stale MPRIS position with small drift keeps smooth position steady.
  assert.deepStrictEqual(s(10.0, 10.4, 10.0, true, false, true), { smooth: 10.4, lastRaw: 10.0 })
  // Large seek jumps immediately.
  assert.deepStrictEqual(s(30.0, 10.4, 10.0, true, false, true), { smooth: 30.0, lastRaw: 30.0 })
  // Small forward drift blends smoothly.
  const b = s(10.8, 10.4, 10.0, true, false, true)
  assert.ok(b.smooth > 10.4 && b.smooth < 10.8)
})

test("syncPosition takes the reading as it is when nothing animates", () => {
  let smooth = 0, last = -1
  for (let i = 0; i < 20; i++) {
    const n = LM.syncPosition(i * 0.5, smooth, last, true, false, false)
    smooth = n.smooth; last = n.lastRaw
    assert.strictEqual(smooth, i * 0.5)
  }
})

test("nextLineIn only times a line due before the next reading", () => {
  const lines = [{ time: 10 }, { time: 12 }]
  assert.ok(Math.abs(LM.nextLineIn(lines, 0, 11.6, 1, 500) - 250) <= 1)
  assert.strictEqual(LM.nextLineIn(lines, 0, 11.0, 1, 500), -1)
  assert.ok(Math.abs(LM.nextLineIn(lines, 0, 11.35, 2, 500) - 250) <= 1)
  assert.ok(Math.abs(LM.nextLineIn(lines, -1, 9.65, 1, 500) - 200) <= 1)
  assert.strictEqual(LM.nextLineIn(lines, 1, 12, 1, 500), -1)
})

test("buildGroupsVariant groups syllables into words and splits CJK", () => {
  const syls = [
    { start: 1.0, end: 1.3, text: "Hel", trailingSpace: false },
    { start: 1.3, end: 1.6, text: "lo", trailingSpace: true },
    { start: 1.6, end: 2.0, text: "world", trailingSpace: false }
  ]
  const g = LM.buildGroupsVariant(syls)
  assert.strictEqual(g.length, 2)
  assert.strictEqual(g[0].text, "Hello")
  assert.strictEqual(g[0].start, 1.0)
  assert.strictEqual(g[0].end, 1.6)
  assert.strictEqual(g[0].trailingSpace, true)
  assert.strictEqual(g[0].syllables.length, 2)
  assert.strictEqual(g[1].text, "world")
  assert.strictEqual(g[1].trailingSpace, false)

  const cjk = LM.buildGroupsVariant([
    { start: 0.0, end: 0.5, text: "あ", trailingSpace: false },
    { start: 0.5, end: 1.0, text: "い", trailingSpace: false }
  ])
  assert.strictEqual(cjk.length, 2)
  assert.strictEqual(cjk[0].text, "あ")
  assert.strictEqual(cjk[1].text, "い")
  assert.strictEqual(LM.buildGroupsVariant([]).length, 0)
})

test("buildDisplayLines handles word-synced lines, duet turns and inter-line gaps", () => {
  const raw = [
    {
      time: 4.0, endTime: 5.5, text: "Hey you",
      words: [
        { start: 4.2, end: 4.7, text: "Hey", trailingSpace: true },
        { start: 4.7, end: 5.5, text: "you", trailingSpace: false }
      ],
      bgText: "oh",
      bgWords: [{ start: 4.9, end: 5.4, text: "oh", trailingSpace: false }],
      translation: "Salut toi",
      romanization: "",
      agent: "v1"
    },
    {
      time: 10.0, endTime: 11.2, text: "Hi back",
      words: [
        { start: 10.0, end: 10.5, text: "Hi", trailingSpace: true },
        { start: 10.5, end: 11.2, text: "back", trailingSpace: false }
      ],
      bgText: "", bgWords: [], translation: "", romanization: "", agent: "v2"
    }
  ]
  const out = LM.buildDisplayLines(raw, true)
  assert.strictEqual(out.length, 4) // intro dots, line 1, inter-line gap dots, line 2
  assert.strictEqual(out[0].isInstrumental, true)
  assert.ok(Math.abs(out[0].endTime - 4.05) < 0.001)
  assert.strictEqual(out[1].isWordSynced, true)
  assert.strictEqual(out[1].oppositeTurn, false)
  assert.strictEqual(out[1].groups.length, 2)
  assert.strictEqual(out[1].bgGroups.length, 1)
  assert.strictEqual(out[1].translation, "Salut toi")
  assert.strictEqual(out[2].isInstrumental, true)
  assert.ok(Math.abs(out[2].time - 5.65) < 0.001)
  assert.ok(Math.abs(out[2].endTime - 9.85) < 0.001)
  assert.strictEqual(out[3].oppositeTurn, true)
  assert.strictEqual(out[3].agent, "v2")
})

test("buildDisplayLines keeps line-only shape when rich fields are empty", () => {
  const raw = [
    { time: 1.0, endTime: 0, text: "Plain", words: [], bgText: "", bgWords: [], translation: "", romanization: "", agent: "" }
  ]
  const out = LM.buildDisplayLines(raw, false)
  assert.strictEqual(out.length, 1)
  assert.deepStrictEqual(Object.keys(out[0]).sort(), ["endTime", "isInstrumental", "text", "time"])
})

test("wordProgress weights multi-syllable words and respects line state", () => {
  const g = {
    text: "moving",
    start: 1.0,
    end: 3.0,
    syllables: [
      { text: "mov", start: 1.0, end: 2.0 },
      { text: "ing", start: 2.0, end: 3.0 }
    ]
  }
  assert.strictEqual(LM.wordProgress(g, 0.5, false, false), 0)
  assert.strictEqual(LM.wordProgress(g, 0.5, false, true), 1)
  assert.strictEqual(LM.wordProgress(g, 0.9, true, false), 0)
  assert.ok(Math.abs(LM.wordProgress(g, 1.5, true, false) - 0.25) < 0.001)
  assert.ok(Math.abs(LM.wordProgress(g, 2.0, true, false) - 0.5) < 0.001)
  assert.strictEqual(LM.wordProgress(g, 3.0, true, false), 1)
  assert.strictEqual(LM.wordProgress({ text: "x", start: 2.0, end: 2.0, syllables: [] }, 2.0, true, false), 0)
  assert.strictEqual(LM.wordProgress({ text: "x", start: 2.0, end: 2.0, syllables: [] }, 2.01, true, false), 1)
  assert.strictEqual(LM.wordProgress(null, 2.0, true, false), 0)
})

console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
