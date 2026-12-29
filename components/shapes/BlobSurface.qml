import QtQuick
import "BlobFill.js" as BlobFill
import "../.."

// One blob group, drawn by shaders/blob.frag: Caelestia's BlobGroup with a
// BlobInvertedRect (the frame, when `framed`) and up to twelve BlobRects.
// Everything Caelestia's C++ works out per frame is done here: the rects'
// corner radii after corner fill (BlobFill.js), and each rect's deformation
// (a BlobDeform's `vec`, passed in `deforms`).
ShaderEffect {
  id: root

  // [[x, y, w, h], ...], up to twelve; a missing or empty rect draws nothing.
  property var rects: []
  // Per rect: a radius, or [tr, br, bl, tl]; -1 (or missing) is `radius`.
  property var corners: []
  property real radius: Tk.rounding.extraLarge
  // BlobGroup.cornerFill.
  property bool cornerFill: true
  // Per rect, a vector4d (m00, m01, m11, liquid neck); missing is no deformation.
  property var deforms: []
  // Liquid motion's ripples and stray drop: up to four [cx, cy, rx, ry, blend]
  // ellipses melted into everything; missing or null is none.
  property var bumps: []
  // [[i, j], ...]: pairs that neither blend nor square each other's corners.
  // Only (5, 6) and (1, 8) are honoured by the shader.
  property var excluded: []

  // The frame: an inverted rect whose hole is `hole`, rounded by holeRadius.
  property bool framed: true
  property rect hole: Qt.rect(0, 0, width, height)
  property real smoothing: Tk.smoothing
  property real frameRadius: Tk.borderRounding
  property color color: Colours.m3surface
  // Glass (core/Glass.qml): Glass.a / Glass.b, or zero for the plain fill,
  // and the pointer its light follows (Glass.pointer).
  property vector4d glassA: Qt.vector4d(0, 0, 0, 0)
  property vector4d glassB: Qt.vector4d(0, 0, 0, 0)
  property vector2d pointer: Qt.vector2d(0, 0)
  // Glass.c / Glass.d (the bevel, its lens, its gleam), and what the lens
  // bends: a GlassBackdrop's texture. Without one the lens stays off, and
  // the sampler gets an empty image (null logs a warning on every surface).
  property vector4d glassC: Qt.vector4d(0, 0, 0, 0)
  property vector4d glassD: Qt.vector4d(0, 0, 0, 0)
  // Per rect, its motion energy (GlassMotion, Glass.motion); missing is still.
  property var motion: []
  property var backdrop: noBackdrop
  property var frosted: noBackdrop
  Image { id: noBackdrop; visible: false }

  readonly property var fill: BlobFill.radii(rects, corners, radius,
    framed ? [hole.x, hole.y, hole.width, hole.height] : null, smoothing, excluded, cornerFill)

  function rectAt(i) {
    const r = rects[i]
    return r && r[2] > 0.5 && r[3] > 0.5 ? Qt.rect(r[0], r[1], r[2], r[3]) : Qt.rect(0, 0, 0, 0)
  }
  function radiiAt(i) {
    const c = fill[i]
    return c ? Qt.vector4d(c[0], c[1], c[2], c[3]) : Qt.vector4d(0, 0, 0, 0)
  }
  function deformAt(i) { return deforms[i] || Qt.vector4d(1, 0, 1, 0) }
  function bumpAt(i) {
    const b = bumps[i]
    return b ? Qt.vector4d(b[0], b[1], b[2], b[3]) : Qt.vector4d(0, 0, 0, 0)
  }
  function bumpBlend(i) { const b = bumps[i]; return b ? b[4] : 0 }
  function motionAt(i) { return motion[i] || 0 }
  function excludes(i, j) { return excluded.some(p => (p[0] === i && p[1] === j) || (p[0] === j && p[1] === i)) }

  fragmentShader: Qt.resolvedUrl("../../shaders/blob.frag.qsb")
  // The grid blob.vert drops empty cells from (its GRID). Glass draws every
  // cell, so it needs none.
  vertexShader: Qt.resolvedUrl("../../shaders/blob.vert.qsb")
  mesh: GridMesh { resolution: root.glassA.x > 0 ? Qt.size(1, 1) : Qt.size(192, 108) }

  property size res: Qt.size(width, height)
  property real holeRadius: framed ? frameRadius : -1
  property rect r0: rectAt(0)
  property rect r1: rectAt(1)
  property rect r2: rectAt(2)
  property rect r3: rectAt(3)
  property rect r4: rectAt(4)
  property rect r5: rectAt(5)
  property rect r6: rectAt(6)
  property rect r7: rectAt(7)
  property rect r8: rectAt(8)
  property rect r9: rectAt(9)
  property rect r10: rectAt(10)
  property rect r11: rectAt(11)
  property vector4d c0: radiiAt(0)
  property vector4d c1: radiiAt(1)
  property vector4d c2: radiiAt(2)
  property vector4d c3: radiiAt(3)
  property vector4d c4: radiiAt(4)
  property vector4d c5: radiiAt(5)
  property vector4d c6: radiiAt(6)
  property vector4d c7: radiiAt(7)
  property vector4d c8: radiiAt(8)
  property vector4d c9: radiiAt(9)
  property vector4d c10: radiiAt(10)
  property vector4d c11: radiiAt(11)
  property vector4d d0: deformAt(0)
  property vector4d d1: deformAt(1)
  property vector4d d2: deformAt(2)
  property vector4d d3: deformAt(3)
  property vector4d d4: deformAt(4)
  property vector4d d5: deformAt(5)
  property vector4d d6: deformAt(6)
  property vector4d d7: deformAt(7)
  property vector4d d8: deformAt(8)
  property vector4d d9: deformAt(9)
  property vector4d d10: deformAt(10)
  property vector4d d11: deformAt(11)
  property real excl56: excludes(5, 6) ? 1 : 0
  property real excl18: excludes(1, 8) ? 1 : 0
  property vector4d b0: bumpAt(0)
  property vector4d b1: bumpAt(1)
  property vector4d b2: bumpAt(2)
  property vector4d b3: bumpAt(3)
  property vector4d m0: Qt.vector4d(motionAt(0), motionAt(1), motionAt(2), motionAt(3))
  property vector4d m1: Qt.vector4d(motionAt(4), motionAt(5), motionAt(6), motionAt(7))
  property vector4d m2: Qt.vector4d(motionAt(8), motionAt(9), motionAt(10), motionAt(11))
  property vector4d bk: Qt.vector4d(bumpBlend(0), bumpBlend(1), bumpBlend(2), bumpBlend(3))
}
