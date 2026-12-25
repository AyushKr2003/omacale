// node tests/test-settings.js -- modules/settings/SettingsModel.js: every
// display setting lives once, on the Display sub-pages, and every "nav" row
// leads to a page that exists.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../modules/settings/SettingsModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.M = { pages, subpages, pageById, searchRows, whenHolds, pathTo }", ctx)
const M = ctx.M
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
const all = []
for (const p of M.pages) for (const r of p.rows) all.push({ page: p.id, r })
for (const id in M.subpages) for (const r of M.subpages[id].rows) all.push({ page: id, r })
const where = key => all.filter(x => x.r.key === key).map(x => x.page)

test("every display setting is on one Display sub-page, once", () => {
  const expect = {
    "display.cursorSize": "displayText", "display.zeroScaling": "displayText",
    "display.linkBrightness": "displayBrightness", "services.brightnessStep": "displayBrightness", "bar.scroll.brightness": "displayBrightness",
    "display.nightSchedule": "displayNight", "display.nightFrom": "displayNight", "display.nightTo": "displayNight",
    "display.quickOnConnect": "displayProfiles", "notifs.screen": "displayShell", "osd.screen": "displayShell"
  }
  for (const k in expect) assert.deepStrictEqual(where(k), [expect[k]], k + " is on " + where(k).join(", "))
})
test("the per-screen bar and desktop pickers are only on Shell on each screen", () => {
  const screens = all.filter(x => x.r.comp === "screens").map(x => x.page + ":" + x.r.mode)
  assert.deepStrictEqual(screens.sort(), ["displayShell:bar", "displayShell:desktop"])
})
test("every nav row leads to a page that exists", () => {
  for (const x of all) if (x.r.type === "nav") assert.ok(M.pageById(x.r.page), x.page + " -> " + x.r.page)
})
test("search finds the moved rows on their new pages", () => {
  assert.deepStrictEqual([...M.searchRows("brightness step").map(r => r.where)], ["Brightness"])
  assert.deepStrictEqual([...M.searchRows("cursor size").map(r => r.where)], ["Text and cursor"])
})
test("custom times are every half hour", () => {
  const o = M.pageById("displayNight").rows.find(r => r.key === "display.nightFrom").options
  assert.strictEqual(o.length, 48); assert.strictEqual(o[0].value, "00:00"); assert.strictEqual(o[47].value, "23:30")
})
test("taskbar apps are reachable, searchable and opt-in", () => {
  const page = M.pageById("taskbarApps")
  assert.ok(page)
  assert.deepStrictEqual(where("bar.apps.enabled"), ["taskbarApps"])
  assert.ok(M.pageById("taskbarAppPicker"))
  assert.ok(M.searchRows("visible slots").some(r => r.key === "bar.apps.maxShown"))
})
test("desktop clock style rows match Defaults.js and Config.qml", () => {
  const defSrc = fs.readFileSync(path.join(__dirname, "../core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, "")
  const dCtx = {}
  vm.runInNewContext(defSrc + "\nthis.D = { values, get }", dCtx)
  const cfgSrc = fs.readFileSync(path.join(__dirname, "../core/Config.qml"), "utf8")
  const desk = M.pageById("deskClock").rows.filter(r => r.key && r.key.indexOf("background.desktopClock.") === 0)
  assert.ok(desk.some(r => r.key === "background.desktopClock.style"))
  const optBlock = cfgSrc.slice(cfgSrc.indexOf("property JsonObject desktopClock:"))
  const optsSection = optBlock.slice(optBlock.indexOf("property JsonObject options:"))
  for (const r of desk) {
    assert.notStrictEqual(dCtx.D.get(dCtx.D.values, r.key), undefined, "missing in Defaults.js: " + r.key)
    const leaf = r.key.split(".").pop()
    const hay = r.key.indexOf(".options.") >= 0 ? optsSection : optBlock
    assert.ok(new RegExp("property\\s+\\w+\\s+" + leaf + "\\s*:").test(hay), "missing in Config.qml: " + r.key)
  }
  const clockCfg = (enabled, style) => k => k === "background.desktopClock.enabled" ? enabled : (k === "background.desktopClock.style" ? style : undefined)
  const secRow = desk.find(r => r.key === "background.desktopClock.options.showSeconds")
  assert.strictEqual(M.whenHolds(secRow.when, clockCfg(true, "classic")), true)
  assert.strictEqual(M.whenHolds(secRow.when, clockCfg(true, "stacked")), true)
  assert.strictEqual(M.whenHolds(secRow.when, clockCfg(true, "smooth")), true)
  assert.strictEqual(M.whenHolds(secRow.when, clockCfg(true, "cookie")), false)
  assert.strictEqual(M.whenHolds(secRow.when, clockCfg(true, "pixel")), false)
  assert.strictEqual(M.whenHolds(secRow.when, clockCfg(false, "classic")), false)
  const shapeRow = desk.find(r => r.key === "background.desktopClock.options.shape")
  assert.strictEqual(M.whenHolds(shapeRow.when, clockCfg(true, "cookie")), true)
  assert.strictEqual(M.whenHolds(shapeRow.when, clockCfg(true, "classic")), false)
})
test("desktop lyrics rows match Defaults.js and Config.qml", () => {
  const defSrc = fs.readFileSync(path.join(__dirname, "../core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, "")
  const dCtx = {}
  vm.runInNewContext(defSrc + "\nthis.D = { values, get }", dCtx)
  const cfgSrc = fs.readFileSync(path.join(__dirname, "../core/Config.qml"), "utf8")
  const desk = M.pageById("deskLyrics").rows.filter(r => r.key && r.key.indexOf("background.desktopLyrics.") === 0)
  assert.ok(desk.some(r => r.key === "background.desktopLyrics.enabled"))
  assert.ok(desk.some(r => r.key === "background.desktopLyrics.style"))
  assert.strictEqual(dCtx.D.get(dCtx.D.values, "background.desktopLyrics.enabled"), false)
  assert.strictEqual(dCtx.D.get(dCtx.D.values, "background.desktopLyrics.x"), -1)
  assert.strictEqual(dCtx.D.get(dCtx.D.values, "background.desktopLyrics.y"), -1)
  const start = cfgSrc.indexOf("property JsonObject desktopLyrics:")
  const end = cfgSrc.indexOf("property JsonObject desktopWidgets:")
  const lyrBlock = cfgSrc.slice(start, end)
  const optsSection = lyrBlock.slice(lyrBlock.indexOf("property JsonObject options:"))
  const bgSection = lyrBlock.slice(lyrBlock.indexOf("property JsonObject background:"), lyrBlock.indexOf("property JsonObject shadow:"))
  const shSection = lyrBlock.slice(lyrBlock.indexOf("property JsonObject shadow:"), lyrBlock.indexOf("property JsonObject options:"))
  for (const r of desk) {
    assert.notStrictEqual(dCtx.D.get(dCtx.D.values, r.key), undefined, "missing in Defaults.js: " + r.key)
    const leaf = r.key.split(".").pop()
    const hay = r.key.indexOf(".options.") >= 0 ? optsSection
      : r.key.indexOf(".background.") >= 0 ? bgSection
      : r.key.indexOf(".shadow.") >= 0 ? shSection
      : lyrBlock
    assert.ok(new RegExp("property\\s+\\w+\\s+" + leaf + "\\s*:").test(hay), "missing in Config.qml: " + r.key)
  }
  const posRow = desk.find(r => r.key === "background.desktopLyrics.position")
  assert.deepStrictEqual(Object.assign({}, posRow.reset), { "background.desktopLyrics.x": -1, "background.desktopLyrics.y": -1 })
  const bgOpRow = desk.find(r => r.key === "background.desktopLyrics.background.opacity")
  assert.strictEqual(M.whenHolds(bgOpRow.when, k => k === "background.desktopLyrics.enabled" || k === "background.desktopLyrics.background.enabled"), true)
  assert.strictEqual(M.whenHolds(bgOpRow.when, k => k === "background.desktopLyrics.enabled"), false)
})
test("dashboard settings rows match Defaults.js and Config.qml, and search finds Notes and Focus", () => {
  const defSrc = fs.readFileSync(path.join(__dirname, "../core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, "")
  const dCtx = {}
  vm.runInNewContext(defSrc + "\nthis.D = { values, get }", dCtx)
  const cfgSrc = fs.readFileSync(path.join(__dirname, "../core/Config.qml"), "utf8")
  const dashRows = M.pageById("dashboard").rows
  for (const r of dashRows) {
    if (!r.key) continue
    assert.notStrictEqual(dCtx.D.get(dCtx.D.values, r.key), undefined, "missing in Defaults.js: " + r.key)
    const leaf = r.key.split(".").pop()
    assert.ok(new RegExp("property\\s+\\w+\\s+" + leaf + "\\s*:").test(cfgSrc), "missing in Config.qml: " + r.key)
  }
  assert.ok(dashRows.some(r => r.comp === "dashboardTabs"))
  assert.ok(dashRows.some(r => r.comp === "shapePicker" && r.key === "dashboard.profileShape"))
  assert.ok(M.searchRows("notes").some(r => r.where === "Dashboard" && r.key === "dashboard.tabs.notes"))
  assert.ok(M.searchRows("focus").some(r => r.where === "Dashboard" && r.key === "dashboard.tabs.focus"))
})
test("a sub-page opens under its page, old ids still work", () => {
  const at = id => JSON.stringify(M.pathTo(id))
  assert.strictEqual(at("style"), JSON.stringify({ page: "style", stack: [] }))
  assert.strictEqual(at("workspaces"), JSON.stringify({ page: "panels", stack: ["taskbar", "workspaces"] }))
  assert.strictEqual(at("desktop"), JSON.stringify({ page: "background", stack: [] }))
  for (const id of Object.keys(M.subpages)) {
    const p = M.pathTo(id)
    assert.ok(M.pages.some(x => x.id === p.page), id + " hangs from no page")
    assert.strictEqual(p.stack[p.stack.length - 1], id)
  }
})
test("every row's key has a default", () => {
  const src = fs.readFileSync(path.join(__dirname, "../core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, ""), c = {}
  vm.runInNewContext(src + "\nthis.D = { values, get }", c)
  const rows = [].concat(...M.pages.map(p => p.rows), ...Object.keys(M.subpages).map(k => M.subpages[k].rows))
  for (const r of rows.concat(...rows.map(r => r.search || []))) {
    if (r.key) assert.notStrictEqual(c.D.get(c.D.values, r.key), undefined, r.key)
    for (const k of r.keys || []) assert.notStrictEqual(c.D.get(c.D.values, k), undefined, k)
  }
})
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
