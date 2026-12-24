// node tests/test-islands.js -- unit tests for core/IslandMath.js: insets,
// reach, exclusive zones, inline top-bar fit, point-in-island hit testing,
// and sidebar/utilities/session/OSD spacing across all four bar edges.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/IslandMath.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.I = { zoneFor, barReach, barInset, edgeInset, hideExtra, fitsInline, shiftedRects, pointInBarIsland, sidebarSplit, sessionShift, osdShift, toEdges, barStrip }", ctx)
const I = ctx.I
const plain = v => JSON.parse(JSON.stringify(v))
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

const edges = ["left", "right", "top", "bottom"]
const border = 10
const barWidth = 60
const islandGap = 8
const barZone = barWidth + islandGap

// ---- zoneFor
test("zoneFor matches old formulas with islands off on all four edges", () => {
  for (const barPos of edges) {
    for (const edge of edges) {
      const oldZone = edge === barPos ? barWidth : border
      assert.strictEqual(I.zoneFor(edge, barPos, true, false, false, barWidth, barWidth, border), oldZone)
      assert.strictEqual(I.zoneFor(edge, barPos, false, false, false, barWidth, barWidth, border), border)
      assert.strictEqual(I.zoneFor(edge, barPos, true, true, false, barWidth, barWidth, border), border)
    }
  }
})

test("zoneFor reserves barZone on persistent visible edge and 0 elsewhere with islands on", () => {
  for (const barPos of edges) {
    for (const edge of edges) {
      const expected = edge === barPos ? barZone : 0
      assert.strictEqual(I.zoneFor(edge, barPos, true, false, true, barZone, barWidth, border), expected)
      assert.strictEqual(I.zoneFor(edge, barPos, false, false, true, barZone, barWidth, border), 0)
      assert.strictEqual(I.zoneFor(edge, barPos, true, true, true, barZone, barWidth, border), 0)
    }
  }
})

// ---- barReach, barInset, edgeInset, hideExtra
test("islands off: barReach and barInset both equal old bw formula", () => {
  for (const prog of [0, 0.3, 0.5, 1]) {
    for (const fsVal of [0, 0.4, 1]) {
      const oldBw = (border + (barWidth - border) * prog) * (1 - fsVal)
      assert.strictEqual(I.barReach(false, border, barWidth, barWidth, prog, fsVal), oldBw)
      assert.strictEqual(I.barInset(false, border, barWidth, barWidth, 0, prog, fsVal), oldBw)
      assert.strictEqual(I.edgeInset(false, border, 0, fsVal), border * (1 - fsVal))
      assert.strictEqual(I.hideExtra(false, oldBw), 0)
    }
  }
})

test("islands on: gap on both sides when shown, one gap when hidden, zero in fullscreen", () => {
  assert.strictEqual(I.barReach(true, border, barWidth, barZone, 1, 0), barZone)
  assert.strictEqual(I.barInset(true, border, barWidth, barZone, islandGap, 1, 0), islandGap + barZone)
  assert.strictEqual(I.edgeInset(true, border, islandGap, 0), islandGap)

  assert.strictEqual(I.barReach(true, border, barWidth, barZone, 0, 0), 0)
  assert.strictEqual(I.barInset(true, border, barWidth, barZone, islandGap, 0, 0), islandGap)
  assert.strictEqual(I.edgeInset(true, border, islandGap, 0), islandGap)

  assert.strictEqual(I.barReach(true, border, barWidth, barZone, 0.5, 0), barZone * 0.5)
  assert.strictEqual(I.barInset(true, border, barWidth, barZone, islandGap, 0.5, 0), islandGap + barZone * 0.5)

  assert.strictEqual(I.barReach(true, border, barWidth, barZone, 1, 1), 0)
  assert.strictEqual(I.barInset(true, border, barWidth, barZone, islandGap, 1, 1), 0)
  assert.strictEqual(I.edgeInset(true, border, islandGap, 1), 0)

  assert.strictEqual(I.hideExtra(true, islandGap + barZone), islandGap + barZone)
  assert.strictEqual(I.hideExtra(true, -3), 0)
})

// ---- fitsInline
test("fitsInline checks mode, edge, visibility, centerFree, and room between reaches", () => {
  const base = {
    islands: true, barPos: "top", islandMode: "sections", barVisible: true,
    centerFree: true, startReach: 300, endReach: 1620, screenWidth: 1920,
    gap: 8, itemWidth: 200
  }
  assert.strictEqual(I.fitsInline(base), true)
  assert.strictEqual(I.fitsInline({ ...base, islandMode: "widgets" }), true)
  assert.strictEqual(I.fitsInline({ ...base, islands: false }), false)
  assert.strictEqual(I.fitsInline({ ...base, islandMode: "unified" }), false)
  assert.strictEqual(I.fitsInline({ ...base, barVisible: false }), false)
  assert.strictEqual(I.fitsInline({ ...base, centerFree: false }), false)
  assert.strictEqual(I.fitsInline({ ...base, itemWidth: 0 }), false)
  for (const pos of ["left", "right", "bottom"]) {
    assert.strictEqual(I.fitsInline({ ...base, barPos: pos }), false)
  }
  // Exact fit: screen center 960, half = 652 -> [308, 1612] fits [300+8, 1620-8].
  assert.strictEqual(I.fitsInline({ ...base, itemWidth: 1304 }), true)
  // 2px wider does not fit.
  assert.strictEqual(I.fitsInline({ ...base, itemWidth: 1306 }), false)
  // Asymmetric reaches: end side tighter.
  assert.strictEqual(I.fitsInline({ ...base, startReach: 100, endReach: 1068, itemWidth: 200 }), true)
  assert.strictEqual(I.fitsInline({ ...base, startReach: 100, endReach: 1067, itemWidth: 200 }), false)
})

// ---- shiftedRects and pointInBarIsland
test("shiftedRects translates rects into window coordinates", () => {
  assert.deepStrictEqual(plain(I.shiftedRects([[0, 10, 40, 100], [0, 200, 40, 80]], 8, 2)), [
    [8, 12, 40, 100], [8, 202, 40, 80]
  ])
  assert.deepStrictEqual(plain(I.shiftedRects([], 8, 8)), [])
  assert.deepStrictEqual(plain(I.shiftedRects(null, 8, 8)), [])
})

test("pointInBarIsland grows islands to the screen edge on all four edges and misses gaps", () => {
  const W = 1920, H = 1080
  // Left bar: two vertical islands at x = 8..56.
  const left = [[8, 10, 48, 200], [8, 400, 48, 300]]
  assert.strictEqual(I.pointInBarIsland(0, 100, left, "left", W, H), true)   // grown to x=0
  assert.strictEqual(I.pointInBarIsland(56, 100, left, "left", W, H), true)  // inner edge
  assert.strictEqual(I.pointInBarIsland(57, 100, left, "left", W, H), false) // past inner edge
  assert.strictEqual(I.pointInBarIsland(20, 300, left, "left", W, H), false) // gap between islands
  assert.strictEqual(I.pointInBarIsland(0, 300, left, "left", W, H), false)  // edge beside gap

  // Right bar: two vertical islands at x = 1864..1912.
  const right = [[1864, 10, 48, 200], [1864, 400, 48, 300]]
  assert.strictEqual(I.pointInBarIsland(1920, 50, right, "right", W, H), true)
  assert.strictEqual(I.pointInBarIsland(1864, 50, right, "right", W, H), true)
  assert.strictEqual(I.pointInBarIsland(1863, 50, right, "right", W, H), false)
  assert.strictEqual(I.pointInBarIsland(1919, 300, right, "right", W, H), false)

  // Top bar: two horizontal islands at y = 8..56.
  const top = [[10, 8, 250, 48], [1600, 8, 300, 48]]
  assert.strictEqual(I.pointInBarIsland(100, 0, top, "top", W, H), true)
  assert.strictEqual(I.pointInBarIsland(100, 56, top, "top", W, H), true)
  assert.strictEqual(I.pointInBarIsland(100, 57, top, "top", W, H), false)
  assert.strictEqual(I.pointInBarIsland(960, 0, top, "top", W, H), false)   // center gap
  assert.strictEqual(I.pointInBarIsland(960, 20, top, "top", W, H), false)

  // Bottom bar: two horizontal islands at y = 1024..1072.
  const bottom = [[10, 1024, 250, 48], [1600, 1024, 300, 48]]
  assert.strictEqual(I.pointInBarIsland(1700, 1080, bottom, "bottom", W, H), true)
  assert.strictEqual(I.pointInBarIsland(1700, 1024, bottom, "bottom", W, H), true)
  assert.strictEqual(I.pointInBarIsland(1700, 1023, bottom, "bottom", W, H), false)
  assert.strictEqual(I.pointInBarIsland(960, 1079, bottom, "bottom", W, H), false)
})

test("pointInBarIsland ignores hidden or off-screen islands", () => {
  assert.strictEqual(I.pointInBarIsland(0, 50, [[-48, 10, 48, 200]], "left", 1920, 1080), false)
  assert.strictEqual(I.pointInBarIsland(1920, 50, [[1920, 10, 48, 200]], "right", 1920, 1080), false)
  assert.strictEqual(I.pointInBarIsland(100, 0, [[10, -48, 250, 48]], "top", 1920, 1080), false)
  assert.strictEqual(I.pointInBarIsland(100, 1080, [[10, 1080, 250, 48]], "bottom", 1920, 1080), false)
  assert.strictEqual(I.pointInBarIsland(20, 20, [[10, 10, 0, 48]], "top", 1920, 1080), false)
})

test("toEdges closes the gap to the screen edge, and leaves an empty rect empty", () => {
  assert.deepStrictEqual(plain(I.toEdges([8, 10, 48, 200], ["left"], 1920, 1080)), [0, 10, 56, 200])
  assert.deepStrictEqual(plain(I.toEdges([1864, 10, 48, 200], ["right"], 1920, 1080)), [1864, 10, 56, 200])
  assert.deepStrictEqual(plain(I.toEdges([500, 64, 800, 300], ["top"], 1920, 1080)), [500, 0, 800, 364])
  assert.deepStrictEqual(plain(I.toEdges([1482, 557, 430, 515], ["right", "bottom"], 1920, 1080)), [1482, 557, 438, 523])
  assert.deepStrictEqual(plain(I.toEdges([8, 10, 0, 200], ["left"], 1920, 1080)), [0, 0, 0, 0])
})
test("barStrip is the whole strip on each edge", () => {
  assert.deepStrictEqual(["left", "right", "top", "bottom"].map(e => plain(I.barStrip(e, 56, 1920, 1080))),
    [[0, 0, 56, 1080], [1864, 0, 56, 1080], [0, 0, 1920, 56], [0, 1024, 1920, 56]])
})

// ---- sidebarSplit
test("sidebarSplit matches old formulas with gap 0", () => {
  const ay = 10, ah = 1060, uh = 400
  const uyOpen = ay + ah - uh
  assert.deepStrictEqual(plain(I.sidebarSplit(ay, ah, uyOpen, uh, 0, false, 0)), { y: ay, h: ah - uh })
  assert.deepStrictEqual(plain(I.sidebarSplit(ay, ah, ay, uh, 0, true, 0)), { y: ay + uh, h: ah - uh })
  // Closed utilities
  assert.deepStrictEqual(plain(I.sidebarSplit(ay, ah, ay + ah + 5, uh, 1, false, 0)), { y: ay, h: ah })
})

test("sidebarSplit separates sidebar and utilities by islandGap scaled with uOff", () => {
  const ay = 8, ah = 1064, uh = 400
  const uyOpen = ay + ah - uh
  assert.deepStrictEqual(plain(I.sidebarSplit(ay, ah, uyOpen, uh, 0, false, islandGap)), { y: ay, h: ah - uh - islandGap })
  assert.deepStrictEqual(plain(I.sidebarSplit(ay, ah, ay, uh, 0, true, islandGap)), { y: ay + uh + islandGap, h: ah - uh - islandGap })
  // Halfway sliding utilities
  const midUy = ay + ah - uh * 0.5
  assert.deepStrictEqual(plain(I.sidebarSplit(ay, ah, midUy, uh, 0.5, false, islandGap)), { y: ay, h: (midUy - islandGap * 0.5) - ay })
  assert.deepStrictEqual(plain(I.sidebarSplit(ay, ah, ay - uh * 0.5, uh, 0.5, true, islandGap)), { y: ay + uh * 0.5 + islandGap * 0.5, h: ah - uh * 0.5 - islandGap * 0.5 })
  // Overshoot clamps gap factor to 1
  assert.deepStrictEqual(plain(I.sidebarSplit(ay, ah, uyOpen, uh, -0.1, false, islandGap)), { y: ay, h: ah - uh - islandGap })
  // Closed clamps gap factor to 0
  assert.deepStrictEqual(plain(I.sidebarSplit(ay, ah, ay + ah + 13, uh, 1, false, islandGap)), { y: ay, h: ah })
})

// ---- sessionShift and osdShift
test("sessionShift and osdShift match old formulas with gap 0", () => {
  assert.strictEqual(I.sessionShift(false, 430, 0, 0), 0)
  assert.strictEqual(I.sessionShift(true, 430, 0, 0), 430)
  assert.strictEqual(I.sessionShift(true, 430, 0.5, 0), 215)
  assert.strictEqual(I.osdShift(false, 430, 1, false, 200, 1, 0), 0)
  assert.strictEqual(I.osdShift(true, 430, 0, false, 200, 1, 0), 430)
  assert.strictEqual(I.osdShift(false, 430, 1, true, 200, 0, 0), 200)
  assert.strictEqual(I.osdShift(true, 430, 0, true, 200, 0, 0), 630)
})

test("sessionShift and osdShift add islandGap scaled by neighbour slide", () => {
  assert.strictEqual(I.sessionShift(false, 430, 0, islandGap), 0)
  assert.strictEqual(I.sessionShift(true, 430, 0, islandGap), 430 + islandGap)
  assert.strictEqual(I.sessionShift(true, 430, 0.5, islandGap), (430 + islandGap) * 0.5)
  assert.strictEqual(I.sessionShift(true, 430, 1, islandGap), 0)

  assert.strictEqual(I.osdShift(true, 430, 0, false, 200, 1, islandGap), 430 + islandGap)
  assert.strictEqual(I.osdShift(false, 430, 1, true, 200, 0, islandGap), 200 + islandGap)
  assert.strictEqual(I.osdShift(true, 430, 0, true, 200, 0, islandGap), 430 + islandGap + 200 + islandGap)
  assert.strictEqual(I.osdShift(true, 430, 0.5, true, 200, 0.25, islandGap), (430 + islandGap) * 0.5 + (200 + islandGap) * 0.75)
})

console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
