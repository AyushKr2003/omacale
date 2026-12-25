// node tests/test-power-dial.js -- modules/session/PowerDial.js: angles for
// 1-6 actions, selectionAt in all four corners, dead zone, confirmable ids,
// corner choice, origin anchoring, hidden/custom items, and centre offsets.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")

function loadLib(rel, exports) {
  const src = fs.readFileSync(path.join(__dirname, rel), "utf8").replace(/^\.pragma.*$/m, "")
  const ctx = {}
  vm.runInNewContext(src + "\nthis.M = { " + exports + " }", ctx)
  return ctx.M
}

const Items = loadLib("../modules/session/SessionItems.js", "IDS, order, shown, sleepKind, icon, command")
const D = loadLib("../modules/session/PowerDial.js", "META, anglesFor, isConfirmable, titleFor, shapeFor, buildActions, angleAt, selectionAt, cornerFor, toDialSpace, defaultOrigin, dialOrigin, centerOffsetY")
const Shapes = loadLib("../components/shapes/ShapeGeom.js", "hasShape")

const j = x => JSON.parse(JSON.stringify(x))

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

const cfg = o => Object.assign({
  gif: true,
  extraButtons: true,
  extraStyle: "compact",
  sleepAction: "hibernate",
  order: Items.IDS,
  hidden: [],
  icons: {},
  commands: {}
}, o)

test("angles for 1 to 6 actions are in [0, 90] and strictly descending", () => {
  for (let n = 1; n <= 6; n++) {
    const a = D.anglesFor(n)
    assert.strictEqual(a.length, n, "count " + n)
    for (let i = 0; i < n; i++) {
      assert.ok(a[i] >= 0 && a[i] <= 90, `count ${n}[${i}]=${a[i]} out of [0,90]`)
      if (i > 0) assert.ok(a[i] < a[i - 1], `count ${n} not strictly descending: ${a}`)
    }
  }
  assert.deepStrictEqual(JSON.parse(JSON.stringify(D.anglesFor(4))), [75, 55, 32, 9])
  assert.deepStrictEqual(JSON.parse(JSON.stringify(D.anglesFor(1))), [45])
  assert.deepStrictEqual(JSON.parse(JSON.stringify(D.anglesFor(0))), [])
})

test("selectionAt hits each action in all four corners after mirroring", () => {
  const actions = D.buildActions(cfg(), "hibernate", Items)
  const edges = ["left", "right", "top", "bottom"]
  const scale = 0.85
  const r = 242 * scale
  for (const edge of edges) {
    const c = D.cornerFor(edge)
    for (let i = 0; i < actions.length; i++) {
      const rad = actions[i].angle * Math.PI / 180
      // Point in screen coordinates relative to the corner origin.
      const dx = (c.flipX ? -1 : 1) * r * Math.cos(rad)
      const dy = (c.flipY ? 1 : -1) * r * Math.sin(rad)
      const local = D.toDialSpace(dx, dy, edge)
      assert.strictEqual(D.selectionAt(local.x, local.y, scale, actions), i, `${edge} action ${i}`)
    }
  }
})

test("dead zone, outside quadrant, invalid scale and empty list return -1", () => {
  const actions = D.buildActions(cfg(), "hibernate", Items)
  assert.strictEqual(D.selectionAt(10, -10, 1, actions), -1)
  assert.strictEqual(D.selectionAt(63.5, 0, 1, actions), -1)
  assert.strictEqual(D.selectionAt(0, -63.5, 1, actions), -1)
  assert.strictEqual(D.selectionAt(63, 0, 0.5, actions), 5) // 63/0.5 = 126 >= 64
  assert.strictEqual(D.selectionAt(-100, -100, 1, actions), -1) // angle 135
  assert.strictEqual(D.selectionAt(100, 100, 1, actions), -1) // angle -45
  assert.strictEqual(D.selectionAt(100, -100, 0, actions), -1)
  assert.strictEqual(D.selectionAt(100, -100, 1, []), -1)
})

test("confirmable ids are only shutdown and reboot; only shutdown is dangerous", () => {
  const actions = D.buildActions(cfg(), "hibernate", Items)
  const confirmable = actions.filter(a => a.confirmable).map(a => a.id).sort()
  const dangerous = actions.filter(a => a.dangerous).map(a => a.id)
  assert.deepStrictEqual(j(confirmable), ["reboot", "shutdown"])
  assert.deepStrictEqual(j(dangerous), ["shutdown"])
  assert.strictEqual(D.isConfirmable("shutdown"), true)
  assert.strictEqual(D.isConfirmable("reboot"), true)
  assert.strictEqual(D.isConfirmable("logout"), false)
  assert.strictEqual(D.isConfirmable("lock"), false)
  assert.strictEqual(D.isConfirmable("hibernate"), false)
  assert.strictEqual(D.isConfirmable("screensaver"), false)
})

test("corner choice maps all four bar edges correctly", () => {
  assert.strictEqual(D.cornerFor("left").corner, "bottom-left")
  assert.strictEqual(D.cornerFor("left").flipX, false)
  assert.strictEqual(D.cornerFor("left").flipY, false)
  assert.strictEqual(D.cornerFor("left").horizontal, false)

  assert.strictEqual(D.cornerFor("right").corner, "bottom-right")
  assert.strictEqual(D.cornerFor("right").flipX, true)
  assert.strictEqual(D.cornerFor("right").flipY, false)
  assert.strictEqual(D.cornerFor("right").horizontal, false)

  assert.strictEqual(D.cornerFor("top").corner, "top-right")
  assert.strictEqual(D.cornerFor("top").flipX, true)
  assert.strictEqual(D.cornerFor("top").flipY, true)
  assert.strictEqual(D.cornerFor("top").horizontal, true)

  assert.strictEqual(D.cornerFor("bottom").corner, "bottom-right")
  assert.strictEqual(D.cornerFor("bottom").flipX, true)
  assert.strictEqual(D.cornerFor("bottom").flipY, false)
  assert.strictEqual(D.cornerFor("bottom").horizontal, true)
})

test("dialOrigin anchors only when power button is shown and within 70 ref px of corner", () => {
  // Left bar, button near bottom-left corner -> anchored.
  const near = D.dialOrigin("left", 1920, 1200, 60, 1, { x: 10, y: 1150, width: 40, height: 30 }, true)
  assert.strictEqual(near.anchored, true)
  assert.strictEqual(near.x, 30)
  assert.strictEqual(near.y, 1165)

  // Left bar, button far from corner -> fallback.
  const far = D.dialOrigin("left", 1920, 1200, 60, 1, { x: 10, y: 600, width: 40, height: 30 }, true)
  assert.strictEqual(far.anchored, false)
  assert.strictEqual(far.x, 30)
  assert.strictEqual(far.y, 1200 - 32)

  // Hidden button -> fallback.
  const hidden = D.dialOrigin("top", 1920, 1200, 56, 1, { x: 1870, y: 10, width: 32, height: 32 }, false)
  assert.strictEqual(hidden.anchored, false)
  assert.strictEqual(hidden.x, 1920 - 32)
  assert.strictEqual(hidden.y, 28)

  // Bottom bar, button near bottom-right corner -> anchored.
  const botNear = D.dialOrigin("bottom", 1920, 1200, 56, 1, { x: 1860, y: 1150, width: 32, height: 32 }, true)
  assert.strictEqual(botNear.anchored, true)
  assert.strictEqual(botNear.x, 1876)
  assert.strictEqual(botNear.y, 1166)

  // Right bar, no button -> fallback.
  const rightDef = D.dialOrigin("right", 1920, 1200, 60, 0.5, null, false)
  assert.strictEqual(rightDef.anchored, false)
  assert.strictEqual(rightDef.x, 1920 - 30)
  assert.strictEqual(rightDef.y, 1200 - 16)
})

test("buildActions respects order, hidden, gif exclusion, sleepKind, icons, commands and valid shapes", () => {
  const all = D.buildActions(cfg(), "hibernate", Items)
  assert.deepStrictEqual(j(all.map(a => a.id)), ["logout", "shutdown", "hibernate", "reboot", "lock", "screensaver"])
  assert.deepStrictEqual(j(all.map(a => a.title)), ["Logout", "Shutdown", "Hibernate", "Reboot", "Lock", "Screensaver"])
  for (const a of all) assert.ok(Shapes.hasShape(a.shape), "unknown shape: " + a.shape)

  const susp = D.buildActions(cfg({
    order: ["reboot", "gif", "hibernate", "logout"],
    hidden: ["lock", "screensaver"],
    icons: { reboot: "refresh" },
    commands: { logout: "custom-logout" }
  }), "suspend", Items)
  assert.deepStrictEqual(j(susp.map(a => a.id)), ["reboot", "hibernate", "logout", "shutdown"])
  assert.strictEqual(susp[0].icon, "refresh")
  assert.strictEqual(susp[1].title, "Suspend")
  assert.ok(Shapes.hasShape(susp[1].shape))
  assert.strictEqual(susp[2].command, "custom-logout")
  assert.strictEqual(susp.length, 4)
  assert.deepStrictEqual(j(susp.map(a => a.angle)), [75, 55, 32, 9])

  // No sleep available drops hibernate.
  const noSleep = D.buildActions(cfg(), "", Items)
  assert.strictEqual(noSleep.some(a => a.id === "hibernate"), false)
  assert.strictEqual(noSleep.length, 5)

  // extraButtons false hides lock and screensaver.
  const noExtra = D.buildActions(cfg({ extraButtons: false }), "hibernate", Items)
  assert.deepStrictEqual(j(noExtra.map(a => a.id)), ["logout", "shutdown", "hibernate", "reboot"])

  // All hidden returns empty array without error.
  const empty = D.buildActions(cfg({ hidden: ["logout", "shutdown", "hibernate", "reboot", "lock", "screensaver"] }), "hibernate", Items)
  assert.deepStrictEqual(j(empty), [])
})

test("centerOffsetY matches reference fractions at 1200h and stays rigid on portrait", () => {
  assert.ok(Math.abs(D.centerOffsetY(0.095, 1200) - 114) < 1e-6)
  assert.ok(Math.abs(D.centerOffsetY(0.318, 1200) - 381.6) < 1e-6)
  const d1 = D.centerOffsetY(0.318, 1200) - D.centerOffsetY(0.095, 1200)
  const d2 = D.centerOffsetY(0.318, 3413) - D.centerOffsetY(0.095, 3413)
  assert.ok(Math.abs(d1 - d2) < 1e-6)
})

console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
