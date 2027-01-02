// node tests/test-emoji.js -- unit tests for core/Emoji.js, over Omarchy's own list when it is installed.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/Emoji.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.E = { parse, rows, takesTone, withTone, parseState, used, toggled, step, CATEGORIES, STARTS, RECENT_MAX }", ctx)
const E = ctx.E
const same = (a, b) => assert.strictEqual(JSON.stringify(a), JSON.stringify(b))
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
const few = E.parse(JSON.stringify([{ e: "😀", k: "grinning face happy" }, { e: "👋", k: "waving hand" }, { e: "🐵", k: "monkey face" }, { e: "🍇", k: "grapes" }, { bad: 1 }]))
const none = E.parseState("")
const emojis = r => r.map(x => x.emoji)

test("categories follow the list's order", () => same(few.map(x => x.cat), ["smileys", "people", "nature", "food"]))
test("a broken list is empty", () => { same(E.parse("{"), []); same(E.parse("{}"), []) })
test("a category", () => same(emojis(E.rows(few, "nature", "", none)), ["🐵"]))
test("the start of the name ranks first", () => same(emojis(E.rows(few, "all", "gr", none)), ["😀", "🍇"]))
test("every word has to match", () => same(emojis(E.rows(few, "all", "face mon", none)), ["🐵"]))
test("a category without a match searches everything", () => same(emojis(E.rows(few, "food", "wav", none)), ["👋"]))
test("searching from Recent searches everything", () => same(emojis(E.rows(few, "recent", "wav", none)), ["👋"]))
test("recent is newest first, once each", () => {
  const s = E.used(E.used(E.used(none, "😀"), "🍇"), "😀")
  same(emojis(E.rows(few, "recent", "", s)), ["😀", "🍇"])
})
test("recent is capped", () => { let s = none; for (let i = 0; i < 99; i++) s = E.used(s, "e" + i); assert.strictEqual(s.recent.length, E.RECENT_MAX) })
test("a favourite toggles", () => { const s = E.toggled(none, "🍇"); same(s.favourites, ["🍇"]); same(E.toggled(s, "🍇").favourites, []) })
test("a broken state is the default", () => { same(E.parseState("x"), none); same(E.parseState('{"tone":9,"recent":[1,"a","a"]}'), { recent: ["a"], favourites: [], tone: 0 }) })
test("skin tones", () => {
  assert.strictEqual(E.withTone("👋", 3), "👋🏽")
  assert.strictEqual(E.withTone("☝️", 1), "☝🏻")
  assert.strictEqual(E.withTone("👩‍🚀", 5), "👩🏿‍🚀")
  assert.strictEqual(E.withTone("🍇", 3), "🍇")
  assert.strictEqual(E.withTone("👨‍👩‍👧", 3), "👨‍👩‍👧")
  assert.strictEqual(E.withTone("👋", 0), "👋")
})
test("keys in the grid", () => {
  assert.strictEqual(E.step(0, 1, 0, 10, 25), 1)
  assert.strictEqual(E.step(0, -1, 0, 10, 25), 0)
  assert.strictEqual(E.step(18, 0, 1, 10, 25), 24)   // onto a short last row
  assert.strictEqual(E.step(22, 0, 1, 10, 25), 22)   // already on it
  assert.strictEqual(E.step(3, 0, -1, 10, 25), 3)
  assert.strictEqual(E.step(0, 0, 1, 10, 0), -1)
})
const real = (process.env.OMARCHY_PATH || "/usr/share/omarchy") + "/shell/plugins/emojis/emojis.json"
if (fs.existsSync(real)) test("Omarchy's list has every category", () => {
  const items = E.parse(fs.readFileSync(real, "utf8"))
  for (const c of Object.values(E.STARTS)) assert(E.rows(items, c, "", none).length > 50, c)
  assert.strictEqual(E.rows(items, "flags", "japan", none)[0].emoji, "🇯🇵")
  assert.strictEqual(E.rows(items, "animals", "", none).length, 0)
})
process.exit(failed ? 1 : 0)
