// node tests/test-menu.js -- MenuService's engine wrapper calls Omarchy's
// matchesQuery with the arguments the installed MenuModel.js takes.
// OMARCHY_PATH picks another Omarchy tree (default /usr/share/omarchy).
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const qml = fs.readFileSync(path.join(__dirname, "../services/MenuService.qml"), "utf8")
const line = re => { const m = qml.match(re); assert.ok(m, "wrapper line not found: " + re); return m[1] }
const cond = line(/readonly property bool matchTakesItems: (.*?)\\n'/)
const fn = line(/'  (function matchesQuery\(.*?)\\n'/)
const wrap = M => vm.runInNewContext("const matchTakesItems = " + cond + "; (" + fn + ")", { M })
let failed = 0
function test(name, run) {
  try { run(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
const call = M => wrap(M)("items", "entry", "query", true, "root")
test("every matchesQuery signature gets its own arguments", () => {
  assert.deepStrictEqual(call({ matchesQuery: function(entry, query, visible) { return [entry, query, visible] } }), ["entry", "query", true])
  assert.deepStrictEqual(call({ matchesQuery: function(entry, query, visible, menu) { return [entry, query, visible, menu] } }), ["entry", "query", true, "root"])
  assert.deepStrictEqual(call({ matchesQuery: function(items, entry, query, visible, menu) { return [items, entry, query, visible, menu] } }), ["items", "entry", "query", true, "root"])
})
const omarchy = process.env.OMARCHY_PATH || "/usr/share/omarchy"
const model = omarchy + "/shell/plugins/menu/MenuModel.js"
if (!fs.existsSync(model)) console.log("  SKIP no " + model)
else test("the installed menu finds a row by its label", () => {
  const ctx = {}
  vm.runInNewContext(fs.readFileSync(model, "utf8").replace(/^\.pragma.*$/m, "") + "\nthis.M = { matchesQuery, mergeMenuSources, parseMenuJsonc }", ctx)
  const menu = ctx.M.mergeMenuSources(ctx.M.parseMenuJsonc(fs.readFileSync(omarchy + "/default/omarchy/omarchy-menu.jsonc", "utf8")), ctx.M.parseMenuJsonc(""))
  const match = wrap(ctx.M)
  const hits = q => menu.itemOrder.filter(id => id !== "root" && match(menu.items, menu.items[id], q, true, "root"))
  const some = menu.itemOrder.map(id => menu.items[id]).find(e => e.parent === "root")
  assert.ok(hits(some.label).includes(some.id), some.label)
  assert.strictEqual(hits("zzqqxx").length, 0)
})
if (failed) process.exit(1)
console.log("all passed")
