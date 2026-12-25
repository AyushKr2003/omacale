// node tests/test-colour-tune.js -- core/ColourTune.js: normalise, role
// completeness against Colours.qml's `om`, readability guarantees, hue
// preservation, panel=1 surface steps, and Thought auto vs reference.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "../core/ColourTune.js"), "utf8").replace(/^\.pragma.*$/m, "")
const ctx = {}
vm.runInNewContext(src + "\nthis.T = { DEFAULTS, normalise, roles, auto, toLch, lchToRgb, contrast }", ctx)
const T = ctx.T

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

function hexToLab(h) {
  const l = T.toLch(h)
  const hr = l.h * Math.PI / 180
  return [l.l, l.c * Math.cos(hr), l.c * Math.sin(hr)]
}
function de76(a, b) {
  const la = hexToLab(a), lb = hexToLab(b)
  return Math.sqrt((la[0] - lb[0]) ** 2 + (la[1] - lb[1]) ** 2 + (la[2] - lb[2]) ** 2)
}
function hueDiff(a, b) {
  const d = Math.abs(((a % 360) + 360) % 360 - ((b % 360) + 360) % 360)
  return d > 180 ? 360 - d : d
}

// Parse the role names that Colours.qml's `om` produces.
function omRoleNames() {
  const qml = fs.readFileSync(path.join(__dirname, "../core/Colours.qml"), "utf8")
  const omStart = qml.indexOf("readonly property var om:")
  const omEnd = qml.indexOf("readonly property bool pureBlack:")
  assert.ok(omStart >= 0 && omEnd > omStart, "could not locate om in Colours.qml")
  const body = qml.slice(omStart, omEnd)
  const names = new Set()
  for (const m of body.matchAll(/\brole\("([a-zA-Z]+)"/g)) {
    const n = m[1], cap = n[0].toUpperCase() + n.slice(1)
    names.add(n); names.add("on" + cap); names.add(n + "Container"); names.add("on" + cap + "Container")
  }
  for (const m of body.matchAll(/\bo\.([a-zA-Z]+)\s*=/g)) names.add(m[1])
  return [...names].sort()
}

const thought = { bg: "#050b15", fg: "#e4edf8", accent: "#b2c8ec", urgent: "#ff8794", magenta: "#d9cafb", green: "#93dbc1", light: false }
const thoughtRef = {
  surface: "#050609", surfaceDim: "#050609", surfaceBright: "#13161b",
  surfaceContainerLowest: "#000000", surfaceContainerLow: "#07090d",
  surfaceContainer: "#0b0d11", surfaceContainerHigh: "#0e1115",
  surfaceContainerHighest: "#111418", surfaceVariant: "#111418",
  onSurface: "#e1e5f0", onSurfaceVariant: "#a5abb8",
  outline: "#707583", outlineVariant: "#424858",
  primary: "#b2c8ec", onPrimary: "#2c415f",
  primaryContainer: "#3e5373", onPrimaryContainer: "#d5e4ff",
  secondary: "#bcc7dc", onSecondary: "#364151",
  secondaryContainer: "#323c4c", onSecondaryContainer: "#b5c0d4",
  tertiary: "#e6daff", onTertiary: "#554a73",
  tertiaryContainer: "#d9cafb", onTertiaryContainer: "#4c4169",
  error: "#fa746f", success: "#b5ccba"
}

const testThemes = [
  { name: "thought", input: thought },
  { name: "dark #121212", input: { bg: "#121212", fg: "#ffffff", accent: "#56a1c3", urgent: "#ff5555", magenta: "#ff79c6", green: "#50fa7b", light: false } },
  { name: "dark #040704", input: { bg: "#040704", fg: "#D3D7B5", accent: "#e33d84", urgent: "#e05252", magenta: "#c678dd", green: "#98c379", light: false } },
  { name: "light #eff1f5", input: { bg: "#eff1f5", fg: "#4c4f69", accent: "#1e66f5", urgent: "#d20f39", magenta: "#8839ef", green: "#40a02b", light: true } },
  { name: "pure black", input: { bg: "#000000", fg: "#000000", accent: "#000000", urgent: "#000000", magenta: "#000000", green: "#000000", light: false } },
  { name: "pure white", input: { bg: "#ffffff", fg: "#ffffff", accent: "#ffffff", urgent: "#ffffff", magenta: "#ffffff", green: "#ffffff", light: true } }
]

const surfRoles = [
  "surface", "surfaceDim", "surfaceBright",
  "surfaceContainerLowest", "surfaceContainerLow", "surfaceContainer",
  "surfaceContainerHigh", "surfaceContainerHighest", "surfaceVariant"
]
const onPairs = [
  ["onPrimary", "primary"], ["onPrimaryContainer", "primaryContainer"],
  ["onSecondary", "secondary"], ["onSecondaryContainer", "secondaryContainer"],
  ["onTertiary", "tertiary"], ["onTertiaryContainer", "tertiaryContainer"],
  ["onError", "error"], ["onErrorContainer", "errorContainer"],
  ["onSuccess", "success"], ["onSuccessContainer", "successContainer"]
]

const plain = o => Object.assign({}, o)

test("normalise clamps values, replaces junk with defaults, and drops unknown keys", () => {
  for (const junk of [null, undefined, 42, "oops", [], true]) {
    assert.deepStrictEqual(plain(T.normalise(junk)), plain(T.DEFAULTS))
  }
  const n = T.normalise({
    panel: -3, tint: 9, soft: NaN,
    accent: "not-a-hex", second: "bogus", extra: 123, __proto__: { bad: true }
  })
  assert.deepStrictEqual(plain(n), { panel: 0, tint: 1, soft: T.DEFAULTS.soft, solid: 0, accent: "", second: T.DEFAULTS.second })
  assert.strictEqual(Object.prototype.hasOwnProperty.call(n, "extra"), false)

  const ok = T.normalise({ panel: 0.4, tint: Infinity, soft: 0.8, accent: "#ABCDEF", second: "contrast" })
  assert.deepStrictEqual(plain(ok), { panel: 0.4, tint: T.DEFAULTS.tint, soft: 0.8, solid: 0, accent: "#abcdef", second: "contrast" })
  assert.strictEqual(T.normalise({ accent: "#123" }).accent, "")
})

test("roles produces the exact role set of Colours.qml's om as #rrggbb strings", () => {
  const expected = omRoleNames()
  assert.strictEqual(expected.length, 36)
  for (const th of testThemes) {
    const out = T.roles(th.input, T.auto(th.input, 0.35))
    assert.deepStrictEqual(Object.keys(out).sort(), expected, th.name)
    for (const k of expected) assert.match(out[k], /^#[0-9a-f]{6}$/, th.name + "." + k + "=" + out[k])
  }
})

test("readability holds across the theme x tune grid", () => {
  for (const th of testThemes) {
    for (const panel of [0, 0.5, 1]) {
      for (const tint of [0, 0.3, 1]) {
        for (const soft of [0, 0.5, 1]) {
          for (const second of ["match", "contrast", "theme"]) {
            for (const accent of ["", "#ff0000", "#00ff00", "#0000ff"]) {
              const r = T.roles(th.input, { panel, tint, soft, accent, second })
              for (const s of surfRoles) {
                assert.ok(T.contrast(r.onSurface, r[s]) >= 7, `${th.name} onSurface/${s} < 7`)
                assert.ok(T.contrast(r.onSurfaceVariant, r[s]) >= 4.5, `${th.name} onSurfaceVariant/${s} < 4.5`)
              }
              assert.ok(T.contrast(r.primary, r.surface) >= 4.5, `${th.name} primary/surface < 4.5`)
              for (const [onK, k] of onPairs) {
                assert.ok(T.contrast(r[onK], r[k]) >= 4.5, `${th.name} ${onK}/${k} < 4.5`)
              }
            }
          }
        }
      }
    }
  }
})

test("Thought auto matches the hand-made reference within stated CIE76 tolerances", () => {
  // Surfaces and primary/secondary/tertiary are tight (<= 3.0 dE76);
  // error and success intentionally preserve the theme's own urgent/green
  // hues instead of Caelestia's fixed pE/pSu hues, so they get a wider bound.
  const maxDe = {
    surface: 2.0, surfaceDim: 2.0, surfaceBright: 2.0,
    surfaceContainerLowest: 1.0, surfaceContainerLow: 2.0,
    surfaceContainer: 2.0, surfaceContainerHigh: 2.0,
    surfaceContainerHighest: 2.0, surfaceVariant: 2.0,
    onSurface: 3.0, onSurfaceVariant: 3.0,
    outline: 3.0, outlineVariant: 3.0,
    primary: 1.0, onPrimary: 3.0, primaryContainer: 3.0, onPrimaryContainer: 3.0,
    secondary: 2.0, onSecondary: 3.0, secondaryContainer: 3.0, onSecondaryContainer: 3.0,
    tertiary: 3.0, onTertiary: 3.0, tertiaryContainer: 3.0, onTertiaryContainer: 3.0,
    error: 18.0, success: 20.0
  }
  for (const wl of [0, 0.35, 0.7, 1]) {
    const r = T.roles(thought, T.auto(thought, wl))
    for (const k in thoughtRef) {
      const d = de76(r[k], thoughtRef[k])
      assert.ok(d <= maxDe[k], `wl=${wl} ${k}: got ${r[k]} vs ref ${thoughtRef[k]}, dE76=${d.toFixed(2)} > ${maxDe[k]}`)
    }
  }
})

test("dark panel=1 keeps surface steps distinguishable; panel=0 tracks bg lightness", () => {
  const stepOrder = [
    "surfaceContainerLowest", "surface", "surfaceContainerLow",
    "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest", "surfaceBright"
  ]
  for (const th of testThemes.filter(x => !x.input.light)) {
    const r1 = T.roles(th.input, { panel: 1, tint: 0.25, soft: 0.3, accent: "", second: "match" })
    const uniq = new Set(stepOrder.map(k => r1[k]))
    assert.strictEqual(uniq.size, stepOrder.length, th.name + " panel=1 steps collapsed")
    for (let i = 1; i < stepOrder.length; i++) {
      assert.ok(T.toLch(r1[stepOrder[i]]).l > T.toLch(r1[stepOrder[i - 1]]).l, th.name + " " + stepOrder[i])
    }
    const r0 = T.roles(th.input, { panel: 0, tint: 0, soft: 0, accent: "", second: "match" })
    assert.ok(Math.abs(T.toLch(r0.surface).l - T.toLch(th.input.bg).l) <= 1.0, th.name + " panel=0 surface L")
    for (const s of surfRoles) {
      assert.ok(T.toLch(r0[s]).c < 1.0, th.name + " tint=0 " + s + " not neutral grey")
    }
  }
})

test("hue is kept across soft, secondary, tertiary, error and success", () => {
  const inp = { bg: "#040704", fg: "#D3D7B5", accent: "#e33d84", urgent: "#e05252", magenta: "#c678dd", green: "#98c379", light: false }
  const accH = T.toLch(inp.accent).h
  const r0 = T.roles(inp, { panel: 0.5, tint: 0.2, soft: 0, accent: "", second: "match" })
  const r1 = T.roles(inp, { panel: 0.5, tint: 0.2, soft: 1, accent: "", second: "match" })
  assert.ok(hueDiff(T.toLch(r0.primary).h, accH) < 5)
  assert.ok(hueDiff(T.toLch(r1.primary).h, accH) < 5)
  assert.ok(T.toLch(r1.primary).c < T.toLch(r0.primary).c, "soft=1 reduces high chroma")
  assert.ok(Math.abs(T.toLch(r1.primary).l - 80) < 3, "soft=1 moves L near 80")
  assert.ok(Math.abs(T.toLch(r1.primary).c - 20) < 3, "soft=1 moves C near 20")
  assert.ok(hueDiff(T.toLch(r1.secondary).h, accH) < 5)
  assert.ok(T.toLch(r1.secondary).c < T.toLch(r1.primary).c)
  assert.ok(hueDiff(T.toLch(r1.tertiary).h, (accH + 30) % 360) < 6, "match tertiary ~ +30")

  const rc = T.roles(inp, { panel: 0.5, tint: 0.2, soft: 0.5, accent: "", second: "contrast" })
  const cd = hueDiff(T.toLch(rc.tertiary).h, accH)
  assert.ok(cd >= 60 && cd <= 180, "contrast hue separation: " + cd)

  const rt = T.roles(inp, { panel: 0.5, tint: 0.2, soft: 0.3, accent: "", second: "theme" })
  assert.ok(hueDiff(T.toLch(rt.tertiary).h, T.toLch(inp.magenta).h) < 6, "theme tertiary follows magenta")

  assert.ok(hueDiff(T.toLch(r0.error).h, T.toLch(inp.urgent).h) < 6, "error keeps red urgent hue")
  assert.ok(hueDiff(T.toLch(r0.success).h, T.toLch(inp.green).h) < 6, "success keeps green hue")

  // Non-red urgent must still yield a clearly red error.
  const odd = T.roles({ bg: "#121212", fg: "#ffffff", accent: "#56a1c3", urgent: "#00ffff", magenta: "#ff79c6", green: "#50fa7b", light: false }, T.DEFAULTS)
  assert.ok(hueDiff(T.toLch(odd.error).h, 25) < 10, "non-red urgent falls back to red")
})

test("auto picks darker panels for brighter wallpapers and softer colours for saturated accents", () => {
  const darkBase = { bg: "#121212", fg: "#ffffff", accent: "#56a1c3", urgent: "#ff5555", magenta: "#ff79c6", green: "#50fa7b", light: false }
  const aLow = T.auto(darkBase, 0.1)
  const aHigh = T.auto(darkBase, 0.9)
  assert.ok(aHigh.panel > aLow.panel, "brighter wallpaper -> darker panel")
  assert.ok(aLow.tint <= 0.4 && aHigh.tint <= 0.4, "low tint")

  const muted = T.auto({ bg: "#121212", fg: "#ffffff", accent: "#b2c8ec", light: false }, 0.3)
  const vivid = T.auto({ bg: "#121212", fg: "#ffffff", accent: "#e33d84", light: false }, 0.3)
  assert.ok(vivid.soft > muted.soft, "more saturated accent -> higher soft")
})

test("auto makes panels solid over a bright wallpaper only", () => {
  const inp = { bg: "#121212", fg: "#ffffff", accent: "#56a1c3", light: false }
  assert.strictEqual(T.auto(inp, 0.03).solid, 0)
  assert.strictEqual(T.auto(inp, 0.2).solid, 0)
  assert.ok(T.auto(inp, 0.55).solid >= 0.6)
  assert.ok(T.auto(inp, 1).solid <= 0.8)
})
console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
