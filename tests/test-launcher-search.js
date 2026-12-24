// node tests/test-launcher-search.js -- unit tests for core/LauncherSearch.js.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/LauncherSearch.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.S = { searchApps, filterList, fuzzyQuality, parseField, parseUsage, bumpUsage, usageJson, clipFiltered, clipKind, wallFolders, currentFolder, folderOf, USAGE_MAX, looksLikeCode, colourOf, textMeta }", ctx)
const S = ctx.S

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

// The launcher's results block as it was before this module, kept to compare.
function legacy(apps, text, favs) {
  const q = text.trim().toLowerCase()
  const fav = e => favs.indexOf(e.id) >= 0 ? 0 : 1
  if (!q) return apps.slice().sort((a, b) => fav(a) - fav(b) || a.name.localeCompare(b.name))
  const scored = []
  for (let i = 0; i < apps.length; i++) {
    const e = apps[i], n = e.name.toLowerCase()
    let s = -1
    if (n === q) s = 0
    else if (n.startsWith(q)) s = 1
    else if (n.split(/\s+/).some(w => w.startsWith(q))) s = 2
    else if (n.indexOf(q) >= 0) s = 3
    else if ((e.genericName || "").toLowerCase().indexOf(q) >= 0) s = 4
    else if ((e.keywords || []).join(" ").toLowerCase().indexOf(q) >= 0) s = 5
    if (s >= 0) scored.push({ e: e, s: s })
  }
  scored.sort((a, b) => a.s - b.s || fav(a.e) - fav(b.e) || a.e.name.localeCompare(b.e.name))
  return scored.map(x => x.e)
}

const app = (id, name, extra) => Object.assign({ id, name, genericName: "", comment: "", keywords: [], categories: [], execString: id, startupClass: "", runInTerminal: false }, extra || {})
const apps = [
  app("firefox", "Firefox", { genericName: "Web Browser", keywords: ["internet", "www"], categories: ["Network", "WebBrowser"], comment: "Browse the web", startupClass: "firefox" }),
  app("fire-tv", "Fire TV Remote"),
  app("code", "Visual Studio Code", { genericName: "Text Editor", keywords: ["vscode", "editor"], categories: ["Development", "IDE"] }),
  app("nvim", "Neovim", { genericName: "Text Editor", categories: ["Utility", "TextEditor"], runInTerminal: true, execString: "nvim %F" }),
  app("btop", "btop++", { genericName: "System Monitor", categories: ["System", "Monitor"], runInTerminal: true }),
  app("steam", "Steam", { categories: ["Game"], keywords: ["games"] }),
  app("lutris", "Lutris", { categories: ["Game"], genericName: "Game Launcher" }),
  app("kitty", "kitty", { genericName: "Terminal", categories: ["System", "TerminalEmulator"] }),
  app("fir", "Fir"),
  app("firefox-dev", "Firefox Developer Edition", { genericName: "Web Browser" }),
  app("gimp", "GNU Image Manipulation Program", { keywords: ["photo", "paint"] }),
  app("at", "@c Tool"),
  app("ZZ", "Éclair"),
  app("dup1", "Dupe"), app("dup2", "Dupe")
]
// Arrays made inside the vm have another Array; copy them for deepStrictEqual.
const ids = l => Array.from(l, e => e.id)
const names = l => Array.from(l, e => e.name)

test("with the defaults the order is the one the launcher had", () => {
  const queries = ["", " ", "f", "fi", "fire", "firefox", "FIREFOX", "web", "editor", "text", "e", "code", "vscode", "game", "s", "st", "tool", "x", "dupe", "browser", "net", "  fire  ", "program", "gnu", "kit", "k i"]
  for (const favs of [[], ["steam"], ["firefox-dev", "nvim"]])
    for (const q of queries)
      assert.deepStrictEqual(ids(S.searchApps(apps, q, { favs })), ids(legacy(apps, q, favs)), JSON.stringify(q) + " favs=" + favs)
})
test("the default order holds with prefix, fuzzy and usage off or empty", () => {
  for (const q of ["fire", "text", "game", "vs", "@c game"])
    assert.deepStrictEqual(ids(S.searchApps(apps, q, { favs: [], usage: null, fuzzy: false, prefix: "" })), ids(legacy(apps, q, [])), q)
  for (const q of ["fire", "text", "game"])
    assert.deepStrictEqual(ids(S.searchApps(apps, q, { favs: [], usage: {} })), ids(legacy(apps, q, [])), q)
})

test("fuzzy: off finds nothing new, on adds matches after every other one", () => {
  assert.deepStrictEqual(ids(S.searchApps(apps, "ffx", {})), [])
  const on = ids(S.searchApps(apps, "ffx", { fuzzy: true }))
  assert.strictEqual(on[0], "firefox")
  const mixed = ids(S.searchApps(apps, "fir", { fuzzy: true }))
  const plain = ids(S.searchApps(apps, "fir", {}))
  assert.deepStrictEqual(mixed.slice(0, plain.length), plain)
})
test("fuzzy: everything the launcher matched still comes first, in its order", () => {
  for (const q of ["fire", "text", "e", "st", "ed", "vs", "sta"]) {
    const plain = ids(S.searchApps(apps, q, {})), fuzzy = ids(S.searchApps(apps, q, { fuzzy: true }))
    assert.deepStrictEqual(fuzzy.slice(0, plain.length), plain, q)
  }
})
test("fuzzy: close and word-start matches beat scattered ones", () => {
  const q = S.fuzzyQuality
  assert.ok(q("vscode", "vsc") > q("visual studio code", "vsc"))
  assert.ok(q("firefox", "frx") > q("fortress of xtreme", "frx"))
  assert.ok(q("firefox", "ffx") > 0 && q("firefox", "ffx") <= 1)
  assert.strictEqual(q("firefox", "xf"), 0)
  assert.strictEqual(q("fire", "fires"), 0)
  assert.strictEqual(q("firefox", "f"), 0)
  assert.ok(q("firefox", "fire") > q("fi_r_e_f", "fire"))
})
test("fuzzy: ranks by quality among fuzzy matches, then favourites, then name", () => {
  const r = ids(S.searchApps(apps, "vsc", { fuzzy: true }))
  assert.strictEqual(r[0], "code")
  const l = [app("a", "Zeta Alpha"), app("b", "Alpha Zeta"), app("c", "Axlpxxhxxa")]
  // "Alpha Zeta" starts on the word; "Zeta Alpha" has it later; the spread-out one is last.
  assert.deepStrictEqual(ids(S.searchApps(l, "alpa", { fuzzy: true })), ["b", "a", "c"])
})
test("fuzzy: spaces in the query are ignored, letters out of order do not match", () => {
  assert.ok(ids(S.searchApps(apps, "v s c", { fuzzy: true })).indexOf("code") >= 0)
  assert.deepStrictEqual(ids(S.searchApps(apps, "xof", { fuzzy: true })), [])
})
test("fuzzy: stays fast on every key press", () => {
  const big = []
  for (let i = 0; i < 5000; i++) big.push(app("id" + i, "Application number " + i + " of the long list " + (i * 7919 % 1000)))
  const t = Date.now()
  for (let k = 0; k < 20; k++) S.searchApps(big, "anlst", { fuzzy: true, favs: ["id5"], usage: { id7: 3 } })
  const per = (Date.now() - t) / 20
  assert.ok(per < 40, "one pass over 5000 apps took " + per + " ms")
})

test("field prefixes: each letter searches its field", () => {
  const p = { prefix: "@" }
  assert.deepStrictEqual(ids(S.searchApps(apps, "@i fire-tv", p)), ["fire-tv"])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@c game", p)).sort(), ["lutris", "steam"])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@d browse", p)), ["firefox"])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@e nvim", p)), ["nvim"])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@w firefox", p)).slice(0, 1), ["firefox"])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@g terminal", p)), ["kitty"])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@k vscode", p)), ["code"])
})
test("field prefixes: @t lists terminal apps, narrowed by name", () => {
  const p = { prefix: "@" }
  assert.deepStrictEqual(ids(S.searchApps(apps, "@t ", p)).sort(), ["btop", "nvim"])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@t neo", p)), ["nvim"])
})
test("field prefixes: the name still counts in the field search", () => {
  assert.ok(ids(S.searchApps(apps, "@c steam", { prefix: "@" })).indexOf("steam") >= 0)
})
test("field prefixes: off with an empty prefix, and only with a space after the letter", () => {
  assert.deepStrictEqual(ids(S.searchApps(apps, "@c game", { prefix: "" })), [])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@cgame", { prefix: "@" })), [])
  assert.strictEqual(S.parseField("@z game", "@"), null)
  assert.strictEqual(S.parseField("@c", "@"), null)
  assert.deepStrictEqual(JSON.parse(JSON.stringify(S.parseField("@C Game", "@"))), { field: "c", q: "game" })
  assert.deepStrictEqual(JSON.parse(JSON.stringify(S.parseField("::k x", "::"))), { field: "k", q: "x" })
})
test("field prefixes: an app whose name contains the prefix is found by its name", () => {
  assert.deepStrictEqual(ids(S.searchApps(apps, "@c tool", { prefix: "@" })).slice(0, 1), ["at"])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@c", { prefix: "@" })), ["at"])
  assert.deepStrictEqual(ids(S.searchApps(apps, "@c tool", { prefix: "" })), ["at"])
})

test("use only breaks ties: tier, favourite, use, then name", () => {
  const l = [app("a", "Alpha Browser"), app("b", "Beta Browser"), app("c", "Browser"), app("d", "Delta Browser")]
  const usage = { a: 1, b: 9, d: 5, c: 0 }
  // "browser": c is an exact match and stays first whatever the counts say.
  assert.deepStrictEqual(ids(S.searchApps(l, "browser", { usage })), ["c", "b", "d", "a"])
  // A favourite beats use.
  assert.deepStrictEqual(ids(S.searchApps(l, "browser", { usage, favs: ["a"] })), ["c", "a", "b", "d"])
  // Equal use falls back to the name.
  assert.deepStrictEqual(ids(S.searchApps(l, "browser", { usage: { a: 2, b: 2, d: 2 } })), ["c", "a", "b", "d"])
  // No query: favourites, use, name.
  assert.deepStrictEqual(ids(S.searchApps(l, "", { usage })), ["b", "d", "a", "c"])
  assert.deepStrictEqual(ids(S.searchApps(l, "", { usage, favs: ["c"] })), ["c", "b", "d", "a"])
})

test("filterList: contains, in its own order; fuzzy ones follow, closest first", () => {
  const acts = [{ name: "Lock" }, { name: "Logout" }, { name: "Shutdown" }, { name: "Reboot" }, { name: "Screenshot" }]
  const t = a => [a.name]
  assert.strictEqual(S.filterList(acts, "", t, true), acts)
  assert.deepStrictEqual(names(S.filterList(acts, "LO", t, false)), ["Lock", "Logout"])
  assert.deepStrictEqual(names(S.filterList(acts, "sht", t, false)), [])
  assert.deepStrictEqual(names(S.filterList(acts, "sht", t, true)), ["Shutdown", "Screenshot"])
  // "oc" is inside Lock; Logout and the rest only match letter by letter.
  assert.deepStrictEqual(names(S.filterList(acts, "oc", t, true)).slice(0, 1), ["Lock"])
  assert.deepStrictEqual(names(S.filterList(acts, "oc", t, false)), ["Lock"])
})

test("usage file: only ids and counts survive", () => {
  assert.deepStrictEqual(JSON.parse(JSON.stringify(S.parseUsage(JSON.stringify({ version: 1, counts: { a: 3, b: "x", c: -1, d: 2.7, "": 4 }, extra: 1 })))), { a: 3, d: 2 })
  assert.deepStrictEqual(JSON.parse(JSON.stringify(S.parseUsage("not json"))), {})
  assert.deepStrictEqual(JSON.parse(JSON.stringify(S.parseUsage("[1,2]"))), {})
  assert.deepStrictEqual(JSON.parse(S.usageJson({ a: 1 })), { version: 1, counts: { a: 1 } })
})
test("usage: a launch makes a new object, and the list is capped", () => {
  const a = { x: 1 }
  const b = S.bumpUsage(a, "x")
  assert.strictEqual(a.x, 1); assert.strictEqual(b.x, 2)
  assert.strictEqual(S.bumpUsage(b, "y").y, 1)
  let c = {}
  for (let i = 0; i < S.USAGE_MAX + 20; i++) c = S.bumpUsage(c, "app" + i)
  assert.ok(Object.keys(c).length <= S.USAGE_MAX + 1)
  assert.strictEqual(c["app" + (S.USAGE_MAX + 19)], 1)
})

test("clipboard filters keep each entry's place in the whole history", () => {
  const h = [
    { type: "text", text: "hello" },
    { type: "image", path: "/a.png", mime: "image/png" },
    { type: "text", text: "file:///home/me/a.txt\nfile:///home/me/b.txt" },
    { type: "text", text: "see file:///not/at/the/start" },
    { type: "image", path: "/b.png", mime: "image/png" },
    { type: "text", text: "world" }
  ]
  const f = (k) => JSON.parse(JSON.stringify(S.clipFiltered(h, k)))
  assert.deepStrictEqual(f("text").map, [0, 3, 5])
  assert.deepStrictEqual(f("images").map, [1, 4])
  assert.deepStrictEqual(f("files").map, [2])
  assert.strictEqual(S.clipFiltered(h, "images").entries[1].path, "/b.png")
  assert.deepStrictEqual(f("images").entries.map(e => e.type), ["image", "image"])
})
test("clipboard filters work on the whole history, not on the capped rows", () => {
  const h = []
  for (let i = 0; i < 80; i++) h.push({ type: "text", text: "t" + i })
  h.push({ type: "image", path: "/old.png", mime: "image/png" })
  const f = S.clipFiltered(h, "images")
  assert.strictEqual(f.entries.length, 1)
  assert.strictEqual(f.map[0], 80)
})

test("wallpaper folders: tabs per folder, labelled, in order", () => {
  const w = p => ({ key: p })
  const walls = [w("/h/.local/state/omarchy/current/theme/backgrounds/1.png"), w("/h/.local/state/omarchy/current/theme/backgrounds/2.png"), w("/h/.config/omarchy/backgrounds/tokyo/3.png")]
  const tabs = JSON.parse(JSON.stringify(S.wallFolders(walls)))
  assert.deepStrictEqual(tabs.map(t => t.text), ["Theme", "Yours"])
  assert.strictEqual(tabs[0].id, "/h/.local/state/omarchy/current/theme/backgrounds")
  assert.strictEqual(S.wallFolders([w("/x/a.png")]).length, 1)
  assert.strictEqual(S.wallFolders([]).length, 0)
  const same = JSON.parse(JSON.stringify(S.wallFolders([w("/p/one/pics/a.png"), w("/p/two/pics/b.png")])))
  assert.deepStrictEqual(same.map(t => t.text), ["one/pics", "two/pics"])
})
test("the current wallpaper's folder: by path, else by file name, else the first", () => {
  const walls = [{ key: "/t/backgrounds/a.png" }, { key: "/u/backgrounds/b.png" }]
  assert.strictEqual(S.currentFolder(walls, "/u/backgrounds/b.png"), "/u/backgrounds")
  assert.strictEqual(S.currentFolder(walls, "/real/place/b.png"), "/u/backgrounds")
  assert.strictEqual(S.currentFolder(walls, "/nowhere/zzz.png"), "/t/backgrounds")
  assert.strictEqual(S.currentFolder([], "/x"), "")
})

test("preview helpers: code guess, colours, counts", () => {
  assert.ok(S.looksLikeCode("const a = 1"))
  assert.ok(S.looksLikeCode("{\"a\": 1}"))
  assert.ok(S.looksLikeCode("/usr/share/omarchy/bin"))
  assert.ok(!S.looksLikeCode("see you at lunch tomorrow"))
  assert.ok(!S.looksLikeCode(""))
  assert.strictEqual(S.colourOf(" #1E90ff "), "#1E90ff")
  assert.strictEqual(S.colourOf("#12"), "")
  assert.strictEqual(S.colourOf("color #fff"), "")
  assert.strictEqual(S.textMeta("a", 0), "1 char")
  assert.strictEqual(S.textMeta("ab\ncd", 0), "5 chars · 2 lines")
  assert.strictEqual(S.textMeta("x".repeat(8192), 8192), "8192+ chars")
})

console.log(failed ? failed + " failed" : "all passed")
process.exit(failed ? 1 : 0)
