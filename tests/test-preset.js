// node tests/test-preset.js -- preset config parity between Defaults.js and
// Config.qml, Preset.qml layer logic, and PresetPicker writing only preset.active.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const root = path.join(__dirname, "..")
const defSrc = fs.readFileSync(path.join(root, "core/Defaults.js"), "utf8").replace(/^\.pragma.*$/m, "")
const dCtx = {}
vm.runInNewContext(defSrc + "\nthis.D = { values, get, keysUnder }", dCtx)
const cfgSrc = fs.readFileSync(path.join(root, "core/Config.qml"), "utf8")
const presetQml = fs.readFileSync(path.join(root, "core/Preset.qml"), "utf8")
const pickerQml = fs.readFileSync(path.join(root, "modules/settings/cards/PresetPicker.qml"), "utf8")
const qmldir = fs.readFileSync(path.join(root, "qmldir"), "utf8")

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

function parseBlock(src, name) {
  const start = src.indexOf("property JsonObject " + name + ":")
  assert.ok(start >= 0, "missing JsonObject " + name + " in Config.qml")
  const open = src.indexOf("{", start)
  let depth = 0, end = -1
  for (let i = open; i < src.length; i++) {
    if (src[i] === "{") depth++
    else if (src[i] === "}" && --depth === 0) { end = i; break }
  }
  assert.ok(end > open, "unclosed JsonObject " + name)
  const body = src.slice(open + 1, end)
  const out = {}
  const re = /property\s+(string|bool|real|int)\s+(\w+)\s*:\s*("[^"]*"|true|false|-?\d+(?:\.\d+)?)/g
  let m
  while ((m = re.exec(body)) !== null) {
    out[m[2]] = { type: m[1], value: JSON.parse(m[3]) }
  }
  return out
}

test("Defaults.js and Config.qml agree on preset keys, types and defaults", () => {
  const defs = dCtx.D.values.preset
  assert.ok(defs && typeof defs === "object", "missing preset in Defaults.js")
  const cfg = parseBlock(cfgSrc, "preset")
  assert.deepStrictEqual(Object.keys(cfg).sort(), Object.keys(defs).sort())
  const typeOf = v => typeof v === "string" ? "string" : typeof v === "boolean" ? "bool" : "real"
  for (const k of Object.keys(defs)) {
    assert.strictEqual(cfg[k].type, typeOf(defs[k]), k + " type mismatch")
    assert.strictEqual(cfg[k].value, defs[k], k + " default mismatch")
  }
  assert.deepStrictEqual([...dCtx.D.keysUnder("preset")].sort(), [
    "preset.active", "preset.barSnow", "preset.snow", "preset.snowAmount", "preset.snowOnBattery"
  ])
})

test("PresetPicker writes only preset.active", () => {
  const sets = [...pickerQml.matchAll(/Config\.set\(\s*"([^"]+)"/g)].map(m => m[1])
  assert.deepStrictEqual(sets, ["preset.active"], "expected only preset.active, got: " + sets.join(", "))
  assert.ok(!/Config\.reset|Config\.o\.\w+\.\w+\s*=/.test(pickerQml), "PresetPicker must not mutate or reset other keys")
  // Simulate picking default/winter against a user state object.
  const userState = {
    "appearance.palette": "omarchy",
    "appearance.seed": "#ff5500",
    "appearance.tunes": { catppuccin: { panel: 0.4 } },
    "preset.active": "default",
    "preset.snow": true,
    "preset.snowAmount": 0.7,
    "preset.snowOnBattery": false
  }
  const before = JSON.stringify(Object.assign({}, userState, { "preset.active": null }))
  for (const pick of ["winter", "default", "winter", "default"]) {
    for (const key of sets) userState[key] = pick
    assert.strictEqual(JSON.stringify(Object.assign({}, userState, { "preset.active": null })), before)
  }
})

test("Preset.qml exposes winter, snow, barSnow, clamped amount and snowing rules", () => {
  assert.ok(/readonly property bool winter:\s*cfg\.active === "winter"/.test(presetQml))
  assert.ok(/readonly property bool snow:\s*winter && cfg\.snow/.test(presetQml))
  assert.ok(/readonly property real amount:\s*Math\.max\(0,\s*Math\.min\(1,\s*cfg\.snowAmount\)\)/.test(presetQml))
  assert.ok(/readonly property bool snowing:\s*snow && \(cfg\.snowOnBattery \|\| !UPower\.onBattery\)/.test(presetQml))
  assert.ok(/readonly property bool barSnow:\s*winter && cfg\.barSnow/.test(presetQml))
})

test("qmldir registers Preset, Snowfall, SnowCap, WinterHat and PresetPicker", () => {
  assert.ok(/^singleton Preset 1\.0 core\/Preset\.qml$/m.test(qmldir))
  assert.ok(/^Snowfall 1\.0 components\/Snowfall\.qml$/m.test(qmldir))
  assert.ok(/^SnowCap 1\.0 components\/SnowCap\.qml$/m.test(qmldir))
  assert.ok(/^WinterHat 1\.0 components\/WinterHat\.qml$/m.test(qmldir))
  assert.ok(/^PresetPicker 1\.0 modules\/settings\/cards\/PresetPicker\.qml$/m.test(qmldir))
})

console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
