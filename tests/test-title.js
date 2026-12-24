// node tests/test-title.js -- unit tests for core/TitleMath.js.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/TitleMath.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.T = { levenshteinGreaterThan }", ctx)
const { levenshteinGreaterThan } = ctx.T

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

function exactLevenshtein(a, b) {
  const m = a.length, n = b.length
  const dp = Array.from({ length: m + 1 }, (_, i) => Array.from({ length: n + 1 }, (_, j) => i === 0 ? j : j === 0 ? i : 0))
  for (let i = 1; i <= m; i++)
    for (let j = 1; j <= n; j++)
      dp[i][j] = Math.min(dp[i - 1][j] + 1, dp[i][j - 1] + 1, dp[i - 1][j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1))
  return dp[m][n]
}

test("equal strings are within threshold 0", () => {
  assert.strictEqual(levenshteinGreaterThan("", "", 0), false)
  assert.strictEqual(levenshteinGreaterThan("Desktop", "Desktop", 0), false)
  assert.strictEqual(levenshteinGreaterThan("Desktop", "Desktop", 2), false)
})

test("negative threshold always returns true", () => {
  assert.strictEqual(levenshteinGreaterThan("", "", -1), true)
  assert.strictEqual(levenshteinGreaterThan("a", "a", -1), true)
})

test("counters and spinners stay at or under 2 edits", () => {
  assert.strictEqual(levenshteinGreaterThan("Inbox (1)", "Inbox (2)", 2), false)
  assert.strictEqual(levenshteinGreaterThan("Inbox (9)", "Inbox (10)", 2), false)
  assert.strictEqual(levenshteinGreaterThan("Inbox (19)", "Inbox (20)", 2), false)
  assert.strictEqual(levenshteinGreaterThan("⠋ Building", "⠙ Building", 2), false)
  assert.strictEqual(levenshteinGreaterThan("00:01 - Timer", "00:02 - Timer", 2), false)
  assert.strictEqual(levenshteinGreaterThan("00:09 - Timer", "00:10 - Timer", 2), false)
})

test("3 or more edits trigger cross-fade", () => {
  assert.strictEqual(levenshteinGreaterThan("Inbox (99)", "Inbox (100)", 2), true)
  assert.strictEqual(levenshteinGreaterThan("01:59 - Timer", "02:00 - Timer", 2), true)
  assert.strictEqual(levenshteinGreaterThan("abc", "def", 2), true)
  assert.strictEqual(levenshteinGreaterThan("Inbox (1)", "Terminal", 2), true)
  assert.strictEqual(levenshteinGreaterThan("a", "abcd", 2), true)
  assert.strictEqual(levenshteinGreaterThan("abcd", "a", 2), true)
  assert.strictEqual(levenshteinGreaterThan("kitten", "sitting", 2), true)
  assert.strictEqual(levenshteinGreaterThan("kitten", "sitting", 3), false)
})

test("length difference boundary", () => {
  assert.strictEqual(levenshteinGreaterThan("hello", "hello!!", 2), false)
  assert.strictEqual(levenshteinGreaterThan("hello", "hello!!!", 2), true)
  assert.strictEqual(levenshteinGreaterThan("", "ab", 2), false)
  assert.strictEqual(levenshteinGreaterThan("", "abc", 2), true)
})

test("full-title comparison distinguishes changes past the elide point", () => {
  const prefix = "Very long document title that will be elided - "
  assert.strictEqual(levenshteinGreaterThan(prefix + "page 1", prefix + "page 2", 2), false)
  assert.strictEqual(levenshteinGreaterThan(prefix + "page 1", prefix + "appendix Z", 2), true)
})

test("null and undefined are coerced to empty string", () => {
  assert.strictEqual(levenshteinGreaterThan(null, undefined, 0), false)
  assert.strictEqual(levenshteinGreaterThan(null, "ab", 2), false)
  assert.strictEqual(levenshteinGreaterThan(undefined, "abc", 2), true)
})

test("matches exact Levenshtein across small pairs and thresholds", () => {
  const words = ["", "a", "b", "ab", "ba", "abc", "acb", "cab", "axc", "abcd", "bcda", "xx"]
  for (const a of words)
    for (const b of words)
      for (const t of [0, 1, 2, 3])
        assert.strictEqual(levenshteinGreaterThan(a, b, t), exactLevenshtein(a, b) > t, `${a} vs ${b} t=${t}`)
})

console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
