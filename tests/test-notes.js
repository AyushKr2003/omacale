// node tests/test-notes.js -- core/NotesModel.js: to-dos, habits, the notes
// file, and the Markdown a note is drawn from.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/NotesModel.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = { Date, Math }
vm.runInNewContext(src + "\nthis.M = { load, blank, due, sorted, completed, rolled, resetsIn, taskShape, snippet, inline, blocks, cursorIn }", ctx)
const M = ctx.M, plain = x => JSON.parse(JSON.stringify(x)), now = new Date(2026, 11, 23, 22, 30)
let failed = 0
function test(name, fn) { try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) } }

test("due dates", () => {
  assert.strictEqual(M.due("", now), null); assert.strictEqual(M.due("soon", now), null)
  assert.deepStrictEqual(["2026-12-22", "2026-12-23", "2026-12-24", "2027-01-02"].map(d => M.due(d, now).label), ["Overdue", "Today", "Tomorrow", "in 10 days"])
})
test("sorting: newest, or by date with undated last; done ones are left out", () => {
  const t = [{ id: "a", createdAt: 1 }, { id: "b", createdAt: 2, due: "2026-12-30" }, { id: "c", createdAt: 3, due: "2026-12-01" }, { id: "d", createdAt: 4, done: true }]
  assert.deepStrictEqual(plain(M.sorted(t, "latest", now).map(x => x.id)), ["c", "b", "a"])
  assert.deepStrictEqual(plain(M.sorted(t, "date", now).map(x => x.id)), ["c", "b", "a"])
  assert.deepStrictEqual(plain(M.sorted(t.map(x => ({ ...x, createdAt: -x.createdAt })), "date", now).map(x => x.id)), ["c", "b", "a"])
})
test("a habit's streak grows day by day, once a day, and starts again after a gap", () => {
  const h = o => ({ id: "h", repeating: true, streak: 3, ...o })
  assert.strictEqual(M.completed(h({ lastCompletedDate: "2026-12-22" }), now).streak, 4)
  assert.strictEqual(M.completed(h({ lastCompletedDate: "2026-12-23" }), now).streak, 3)
  assert.strictEqual(M.completed(h({ lastCompletedDate: "2026-12-20" }), now).streak, 1)
  assert.strictEqual(M.completed({ id: "t" }, now).streak, undefined)
})
test("habits come back the next day, and a missed day ends the streak", () => {
  const same = [{ id: "a", repeating: true, done: true, streak: 2, lastCompletedDate: "2026-12-23" }, { id: "b", done: true }]
  assert.strictEqual(M.rolled(same, now), same)
  const r = M.rolled([{ id: "a", repeating: true, done: true, streak: 2, lastCompletedDate: "2026-12-22" }, { id: "b", repeating: true, done: true, streak: 9, lastCompletedDate: "2026-12-20" }], now)
  assert.deepStrictEqual(plain(r.map(t => [t.done, t.streak])), [[false, 2], [false, 0]])
  assert.strictEqual(M.resetsIn(now), "Resets in 1h")
})
test("a damaged file is refused, a missing or odd one is read as far as it goes", () => {
  for (const raw of ["{", "[]", "null", "3"]) assert.strictEqual(M.load(raw), null, raw)
  assert.deepStrictEqual(plain(M.load("").notes), [])
  const d = M.load(JSON.stringify({ notes: [{ id: "n", title: "x" }, { id: "e", body: " " }, null, 4], todos: "no", settings: { viewMode: "list" }, extra: 1 }))
  assert.deepStrictEqual([d.notes.length, d.todos.length, d.viewMode, d.rest.extra], [1, 0, "list", 1])
})
test("HTML and images stay text, links don't", () => {
  assert.ok(!/<[a-z/!]/i.test(M.inline('a <img src="https://x/t"> `<b>` </b>')))
  assert.ok(!/!\[/.test(M.inline("![x](https://x/t) and !![y][z]")))
  assert.strictEqual(M.inline("[a](https://b)"), "[a](https://b)")
})
test("links take a colour, and only plain ones do", () => {
  const c = s => M.inline(s, "#abcdef"), a = (url, label) => `<a href="${url}" style="color:#abcdef">${label}</a>`
  assert.strictEqual(c("see [a b](https://b/?x=1&y=2)."), "see " + a("https://b/?x=1&amp;y=2", "a b") + ".")
  assert.strictEqual(c("at https://b.c/d now"), "at " + a("https://b.c/d", "https:\u200b//b.c/d") + " now")
  for (const s of ["`[a](https://b)`", "[**a**](https://b)", "[a](file:///etc)", "[&lt;img src=x&gt;](https://b)", "\\[a](https://b)"]) assert.strictEqual(c(s), s)
  for (const s of ["![a](https://b)", '[<img src="https://t">](https://b)', '[a](https://b"><img)', 'https://b"><img src=x>', "[a'](https://b)"])
    assert.ok(!/<(?!\u200b|a href="https:\/\/[^"<>]*" style="color:#abcdef">|\/a>)/.test(c(s)) && !/!\[/.test(c(s)), s)
})
test("blocks", () => {
  const src = "# One\ntext\n- item\n2) two\n> q\n---\n```js\na\nb\n```\n\n| A | B |\n|:-:|--:|\n| 1 | x\\|y |\nend"
  const b = M.blocks(src)
  assert.deepStrictEqual(plain(b.map(x => x.type)), ["h1", "text", "bullet", "number", "quote", "rule", "code", "space", "table", "text"])
  assert.strictEqual(b[6].text, "a\nb"); assert.deepStrictEqual(plain(b[8].rows), [["1", "x|y"]]); assert.deepStrictEqual(plain(b[8].align), ["center", "right"])
  for (const x of b) if (["h1", "text", "bullet", "number", "quote"].includes(x.type)) assert.ok(src.slice(0, x.end).endsWith(x.text), x.type)
  assert.ok(src.slice(0, M.cursorIn(b[6], 0)).endsWith("```js\na")); assert.ok(src.slice(0, M.cursorIn(b[6], 0.9)).endsWith("\nb"))
  assert.ok(src.slice(0, M.cursorIn(b[8], 0.99)).endsWith("x\\|y |"))
  assert.strictEqual(M.blocks("```\nopen").length, 1); assert.strictEqual(M.blocks(" \n ").length, 0)
})
test("previews lose their markup", () => assert.strictEqual(M.snippet("## T\n- **a** `b`\n1. [c](d)"), "T\n• a b\nc"))
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
