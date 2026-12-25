// node tests/test-blob-shader.js -- blob.vert must share blob.frag's uniform
// block and BlobSurface.qml's GridMesh resolution.
const fs = require("fs"), path = require("path"), assert = require("assert")
const root = path.join(__dirname, "..")
const frag = fs.readFileSync(path.join(root, "shaders/blob.frag"), "utf8")
const vert = fs.readFileSync(path.join(root, "shaders/blob.vert"), "utf8")
const surface = fs.readFileSync(path.join(root, "components/shapes/BlobSurface.qml"), "utf8")

function uniformBlock(src, name) {
  const m = src.match(/layout\s*\([^)]*\)\s*uniform\s+buf\s*\{([\s\S]*?)\}\s*;/)
  assert.ok(m, `${name}: uniform buf block not found`)
  return m[1]
    .replace(/\/\*[\s\S]*?\*\//g, "")
    .replace(/\/\/[^\n]*/g, "")
    .split(";")
    .map(s => s.replace(/\s+/g, " ").trim())
    .filter(Boolean)
}

let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}

test("blob.vert and blob.frag uniform blocks match", () => {
  const f = uniformBlock(frag, "blob.frag")
  const v = uniformBlock(vert, "blob.vert")
  assert.deepStrictEqual(v, f)
})

test("blob.vert GRID matches BlobSurface.qml GridMesh resolution", () => {
  const gm = vert.match(/const\s+vec2\s+GRID\s*=\s*vec2\(\s*([\d.]+)\s*,\s*([\d.]+)\s*\)/)
  assert.ok(gm, "blob.vert: GRID not found")
  const mesh = surface.match(/mesh:\s*GridMesh\s*\{\s*resolution:[^}]*?:\s*Qt\.size\(\s*([\d.]+)\s*,\s*([\d.]+)\s*\)\s*\}/)
  assert.ok(mesh, "BlobSurface.qml: GridMesh resolution not found")
  assert.deepStrictEqual([Number(gm[1]), Number(gm[2])], [Number(mesh[1]), Number(mesh[2])])
})

console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)
