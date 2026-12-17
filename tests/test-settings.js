// node tests/test-settings.js -- modules/settings/SettingsModel.js: every
// display setting lives once, on the Display sub-pages, and every "nav" row
// leads to a page that exists.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../modules/settings/SettingsModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.M = { pages, subpages, pageById, searchRows, crumbs, chain, PARENTS }", ctx)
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
test("search results sit under their full path", () => {
  assert.deepStrictEqual(found("active trail"), [["Panels › Taskbar › Workspaces", "Active trail"]])
  assert.deepStrictEqual(found("animation duration"), [["Motion › Timing", "Animation duration"]])
  for (const r of M.searchRows("e")) assert.ok(r.type !== "section" || !/ › .* › .* › .* › /.test(r.text), r.text)
})
test("each part of a search header opens its page", () => {
  const head = q => M.searchRows(q).find(r => r.type === "section")
  const parts = h => [...h.trail].map(t => [t.label, [...t.pages].join("/"), t.section || ""])
  assert.deepStrictEqual(parts(head("active trail")), [["Panels", "panels", ""], ["Taskbar", "panels/taskbar", ""], ["Workspaces", "panels/taskbar/workspaces", ""]])
  assert.deepStrictEqual(parts(head("animation duration")), [["Motion", "liquid", ""], ["Timing", "liquid", "Timing"]])
  // Every header's last page is the page that holds the rows under it.
  let page = null
  for (const r of M.searchRows("e")) {
    if (r.type === "section") { const t = [...r.trail]; page = M.pageById(t[t.length - 1].pages.slice(-1)[0]); continue }
    assert.ok(page && page.rows.includes(r), r.label + " is not on " + (page && page.id))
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
  for (const id of pages) if (id !== "taskbarApps") assert.strictEqual(M.PARENTS[id], "taskbar", id)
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
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
