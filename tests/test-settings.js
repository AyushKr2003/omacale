// node tests/test-settings.js -- modules/settings/SettingsModel.js: every
// display setting lives once, on the Display sub-pages, and every "nav" row
// leads to a page that exists.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../modules/settings/SettingsModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.M = { pages, subpages, pageById, searchRows, whenHolds, pathTo, crumbs, chain, PARENTS }", ctx)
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
// The header above each search result: [header, label] per result row.
const found = q => { let h = ""; const out = []; for (const r of M.searchRows(q)) r.type === "section" ? h = r.text : out.push([h, r.label]); return out }
test("search finds the moved rows on their new pages", () => {
  assert.deepStrictEqual(found("brightness step"), [["Display › Brightness › Scrolling on the bar", "Brightness step"]])
  assert.deepStrictEqual(found("cursor size").map(x => x[0].split(" › ").slice(0, 2).join(" › ")), ["Display › Text and cursor"])
})
test("refining a search keeps the matching controls and their breadcrumbs", () => {
  const broad = M.searchRows("w"), narrow = M.searchRows("  WS  ")
  assert.ok(narrow.length > 1)
  let pos = -1
  for (const row of narrow) {
    const next = broad.indexOf(row, pos + 1)
    assert.ok(next > pos, row.text || row.label)
    pos = next
  }
  assert.deepStrictEqual(narrow, M.searchRows("ws"))
  assert.strictEqual(M.searchRows("  ").length, 0)
})
test("search rechecks visibility, drops empty headers and keeps disabled rows", () => {
  let islands = false
  const get = key => key === "appearance.islands" ? islands : false
  const gap = () => M.searchRows("island edge gap", get)
  assert.strictEqual(gap().length, 0)
  islands = true
  const rows = gap()
  assert.strictEqual(rows.length, 2)
  assert.strictEqual(rows[0].type, "section")
  assert.strictEqual(rows[1].key, "appearance.islandGap")
  islands = false
  assert.strictEqual(gap().length, 0)
  assert.ok(M.searchRows("base transparency level", get).some(r => r.key === "appearance.transparency.base"))
})
test("search results sit under their full path", () => {
  assert.deepStrictEqual(found("active trail"), [["Panels › Taskbar › Workspaces", "Active trail"]])
  assert.deepStrictEqual(found("animation duration"), [["Shell Tokens › Motion › Timing", "Animation duration"]])
  for (const r of M.searchRows("e")) assert.ok(r.type !== "section" || !/ › .* › .* › .* › /.test(r.text), r.text)
})
test("each part of a search header opens its page", () => {
  const head = q => M.searchRows(q).find(r => r.type === "section")
  const parts = h => [...h.trail].map(t => [t.label, [...t.pages].join("/"), t.section || ""])
  assert.deepStrictEqual(parts(head("active trail")), [["Panels", "panels", ""], ["Taskbar", "panels/taskbar", ""], ["Workspaces", "panels/taskbar/workspaces", ""]])
  assert.deepStrictEqual(parts(head("animation duration")), [["Shell Tokens", "tokens", ""], ["Motion", "tokens/liquid", ""], ["Timing", "tokens/liquid", "Timing"]])
  // Every header's last page is the page that holds the rows under it (or their custom r.search).
  let page = null, pool = []
  for (const r of M.searchRows("e")) {
    if (r.type === "section") {
      const t = [...r.trail]
      page = M.pageById(t[t.length - 1].pages.slice(-1)[0])
      pool = page ? [].concat(...page.rows.map(x => x.type === "custom" && x.search ? x.search : [x])) : []
      continue
    }
    assert.ok(page && pool.includes(r), r.label + " is not on " + (page && page.id))
  }
})
test("search still returns every row the old search found", () => {
  const old = q => {
    q = q.toLowerCase()
    const out = []
    const add = (where, rows) => {
      for (const r of rows) {
        if (r.type === "custom" && r.search) { add(where, r.search); continue }
        if (r.type === "section" || r.type === "custom" || r.type === "nav") continue
        if ((r.label + " " + (r.subtext || "") + " " + where).toLowerCase().includes(q)) out.push(where + ":" + (r.key || r.label))
      }
    }
    for (const p of M.pages) add(p.label, p.rows)
    for (const id in M.subpages) add(M.subpages[id].title, M.subpages[id].rows)
    return out.sort()
  }
  for (const q of ["e", "scale", "clock", "lyrics"]) {
    let page = ""
    const got = []
    for (const r of M.searchRows(q)) {
      if (r.type === "section") { page = r.trail[r.trail.length - 1].pages.slice(-1)[0]; continue }
      got.push(M.pageById(page).label + ":" + (r.key || r.label))
    }
    assert.deepStrictEqual(got.sort(), old(q), q)
  }
})
test("every sub-page with settings reaches a top-level page", () => {
  const top = new Set(M.pages.map(p => p.label))
  for (const id in M.subpages) {
    if (!M.subpages[id].rows.some(r => !["section", "custom", "nav"].includes(r.type))) continue
    const c = [...M.crumbs(id)]
    assert.ok(c.length > 1 && top.has(c[0]), id + ": " + c.join(" › "))
  }
  for (const id in M.PARENTS) assert.ok(M.subpages[id] && M.pageById(M.PARENTS[id]), "PARENTS." + id)
})
test("the bar items' pages belong to Taskbar", () => {
  const bl = fs.readFileSync(path.join(__dirname, "../core/BarLayout.js"), "utf8")
  const pages = new Set([...bl.match(/var PAGES = \{([^}]*)\}/)[1].matchAll(/: "(\w+)"/g)].map(m => m[1]))
  for (const id of pages) assert.strictEqual(M.PARENTS[id], "taskbar", id)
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
  const keyed = q => { let h = ""; const out = []; for (const r of M.searchRows(q)) r.type === "section" ? h = r.text : out.push([h, r.key]); return out }
  assert.deepStrictEqual(keyed("notes"), [["Panels › Dashboard › Tabs", "dashboard.tabs.notes"]])
  assert.ok(keyed("focus").some(([h, k]) => h === "Panels › Dashboard › Tabs" && k === "dashboard.tabs.focus"))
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
test("notification popups attach by default and can be switched back to floating", () => {
  const src = fs.readFileSync(path.join(__dirname, "../core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, "")
  const defaults = {}
  vm.runInNewContext(src, defaults)
  assert.strictEqual(defaults.values.notifs.popups.framed, true)
  const cfg = fs.readFileSync(path.join(__dirname, "../core/Config.qml"), "utf8")
  assert.match(cfg, /property JsonObject popups: JsonObject \{[^}]*property bool framed: true/)
  assert.deepStrictEqual(where("notifs.popups.framed"), ["notifications"])
  assert.ok(M.searchRows("attach to frame").some(r => r.type === "toggle" && r.key === "notifs.popups.framed"))
})
test("session style rows match Defaults.js and Config.qml", () => {
  const defSrc = fs.readFileSync(path.join(__dirname, "../core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, "")
  const dCtx = {}
  vm.runInNewContext(defSrc + "\nthis.D = { values, get }", dCtx)
  const cfgSrc = fs.readFileSync(path.join(__dirname, "../core/Config.qml"), "utf8")
  const sStart = cfgSrc.indexOf("property JsonObject session:")
  const sBlock = cfgSrc.slice(sStart, cfgSrc.indexOf("property JsonObject overview:", sStart))
  const expect = {
    "session.style": "drawer",
    "session.dialConfirm": true,
    "session.dialChips": true,
    "session.dialTrack": "rim"
  }
  const sRows = M.pageById("session").rows
  for (const k in expect) {
    assert.strictEqual(dCtx.D.get(dCtx.D.values, k), expect[k], "default mismatch: " + k)
    const leaf = k.split(".").pop()
    assert.ok(new RegExp("property\\s+\\w+\\s+" + leaf + "\\s*:").test(sBlock), "missing in Config.qml: " + k)
    assert.ok(sRows.some(r => r.key === k), "missing row in SettingsModel: " + k)
  }
  const dialCfg = style => k => k === "session.style" ? style : undefined
  assert.strictEqual(M.whenHolds(sRows.find(r => r.key === "session.dialConfirm").when, dialCfg("dial")), true)
  assert.strictEqual(M.whenHolds(sRows.find(r => r.key === "session.dialConfirm").when, dialCfg("drawer")), false)
  assert.strictEqual(M.whenHolds(sRows.find(r => r.key === "session.extraStyle").when, dialCfg("drawer")), true)
  assert.strictEqual(M.whenHolds(sRows.find(r => r.key === "session.extraStyle").when, dialCfg("dial")), false)
})
test("colourTune is on Colours under Palette, searchable, and matches Defaults/Config", () => {
  const defSrc = fs.readFileSync(path.join(__dirname, "../core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, "")
  const dCtx = {}
  vm.runInNewContext(defSrc + "\nthis.D = { values, get, keysUnder }", dCtx)
  const cfgSrc = fs.readFileSync(path.join(__dirname, "../core/Config.qml"), "utf8")
  assert.deepStrictEqual(Object.assign({}, dCtx.D.get(dCtx.D.values, "appearance.tunes")), {})
  assert.ok(dCtx.D.keysUnder("appearance").includes("appearance.tunes"), "appearance.tunes missing from keysUnder")
  assert.ok(/property\s+var\s+tunes\s*:/.test(cfgSrc), "missing property var tunes in Config.qml")
  const cols = M.pageById("colours").rows
  const ct = cols.find(r => r.comp === "colourTune")
  const pal = cols.find(r => r.key === "appearance.palette")
  const seeds = cols.find(r => r.comp === "seeds")
  assert.ok(ct, "colourTune row missing from Colours page")
  assert.ok(pal, "palette row missing from Colours page")
  assert.ok(seeds, "seeds row missing from Colours page")
  const cfg = (palette, active) => k => k === "appearance.palette" ? palette : k === "preset.active" ? active : undefined
  assert.strictEqual(M.whenHolds(ct.when, cfg("omarchy", "default")), true)
  assert.strictEqual(M.whenHolds(ct.when, cfg("omarchy", "other")), true)
  assert.strictEqual(M.whenHolds(ct.when, cfg("omarchy", "winter")), false)
  assert.strictEqual(M.whenHolds(ct.when, cfg("material", "default")), false)
  assert.strictEqual(M.whenHolds(pal.when, cfg("material", "default")), true)
  assert.strictEqual(M.whenHolds(pal.when, cfg("material", "other")), true)
  assert.strictEqual(M.whenHolds(pal.when, cfg("material", "winter")), false)
  assert.strictEqual(M.whenHolds(seeds.when, cfg("material", "default")), true)
  assert.strictEqual(M.whenHolds(seeds.when, cfg("material", "other")), true)
  assert.strictEqual(M.whenHolds(seeds.when, cfg("material", "winter")), false)
  assert.strictEqual(M.whenHolds(seeds.when, cfg("omarchy", "default")), false)
  assert.ok(found("tune colours").some(([h, l]) => h === "Wallpaper & style › Colours › Palette" && l === "Tune colours"))
  assert.ok(found("panel darkness").some(([h, l]) => h === "Wallpaper & style › Colours › Palette" && l === "Tune colours"))
})
test("presets page sits after style, has gated winter rows, and matches Defaults.js", () => {
  const defSrc = fs.readFileSync(path.join(__dirname, "../core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, "")
  const dCtx = {}
  vm.runInNewContext(defSrc + "\nthis.D = { values, get, keysUnder }", dCtx)
  const styleIdx = M.pages.findIndex(p => p.id === "style")
  const presetsIdx = M.pages.findIndex(p => p.id === "presets")
  assert.strictEqual(presetsIdx, styleIdx + 1, "presets page must follow style")
  const p = M.pages[presetsIdx]
  assert.strictEqual(p.label, "Presets")
  assert.strictEqual(p.category, "appearance")
  assert.strictEqual(p.description, "Default, winter")
  assert.ok(p.rows.some(r => r.type === "custom" && r.comp === "presets"))
  assert.ok(p.rows.some(r => r.type === "section" && r.text === "Winter"))
  const pageQml = fs.readFileSync(path.join(__dirname, "../modules/settings/SettingsPage.qml"), "utf8")
  assert.ok(/presets:\s*"cards\/PresetPicker\.qml"/.test(pageQml), "presets missing from SettingsPage.qml files map")
  const winterExpect = {
    "preset.active": "default", "preset.snow": true, "preset.snowAmount": 0.5,
    "preset.snowOnBattery": false, "preset.barSnow": true
  }
  for (const k in winterExpect) assert.strictEqual(dCtx.D.get(dCtx.D.values, k), winterExpect[k], "default mismatch: " + k)
  const snowRow = p.rows.find(r => r.key === "preset.snow")
  const amtRow = p.rows.find(r => r.key === "preset.snowAmount")
  const barSnowRow = p.rows.find(r => r.key === "preset.barSnow")
  const batRow = p.rows.find(r => r.key === "preset.snowOnBattery")
  assert.ok(snowRow && snowRow.hide === true && snowRow.label === "Falling snow")
  assert.ok(amtRow && amtRow.hide === true && amtRow.label === "Snow amount")
  assert.ok(barSnowRow && barSnowRow.hide === true && barSnowRow.label === "Snow on the bar")
  assert.ok(batRow && batRow.hide === true && batRow.label === "Snow on battery")
  const pCfg = (active, snow) => k => k === "preset.active" ? active : k === "preset.snow" ? snow : undefined
  assert.strictEqual(M.whenHolds(snowRow.when, pCfg("default", true)), false)
  assert.strictEqual(M.whenHolds(snowRow.when, pCfg("unknown", true)), false)
  assert.strictEqual(M.whenHolds(snowRow.when, pCfg("winter", false)), true)
  assert.strictEqual(M.whenHolds(barSnowRow.when, pCfg("default", true)), false)
  assert.strictEqual(M.whenHolds(barSnowRow.when, pCfg("winter", false)), true)
  assert.strictEqual(M.whenHolds(amtRow.when, pCfg("winter", true)), true)
  assert.strictEqual(M.whenHolds(amtRow.when, pCfg("winter", false)), false)
  assert.strictEqual(M.whenHolds(amtRow.when, pCfg("default", true)), false)
  assert.strictEqual(M.whenHolds(batRow.when, pCfg("winter", true)), true)
  assert.strictEqual(M.whenHolds(batRow.when, pCfg("winter", false)), false)
  assert.strictEqual(M.whenHolds(batRow.when, pCfg("default", true)), false)
  assert.ok(found("presets").some(([h, l]) => h === "Presets" && l === "Presets"))
  assert.ok(found("winter").some(([h, l]) => h === "Presets" && l === "Presets"))
  assert.ok(found("falling snow").some(([h, l]) => h === "Presets › Winter" && l === "Falling snow"))
  assert.ok(found("snow on the bar").some(([h, l]) => h === "Presets › Winter" && l === "Snow on the bar"))
  assert.ok(found("snow on battery").some(([h, l]) => h === "Presets › Winter" && l === "Snow on battery"))
  assert.strictEqual(JSON.stringify(M.pathTo("presets")), JSON.stringify({ page: "presets", stack: [] }))
})
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
