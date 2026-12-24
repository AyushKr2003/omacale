.pragma library

// Pure geometry helpers for islands mode (appearance.islands). With islands
// off every function returns the exact pre-islands formula. Plain JS, so
// tests/test-islands.js runs it under node.

function clamp01(v) {
  return v < 0 ? 0 : v > 1 ? 1 : v
}

// Exclusive zone reserved on one screen edge.
function zoneFor(edge, barPos, persistent, barOff, islands, barZone, barWidth, border) {
  if (edge === barPos && persistent && !barOff) return islands ? barZone : barWidth
  return islands ? 0 : border
}

// How far the bar reaches in from its screen edge.
function barReach(islands, border, barWidth, barZone, barProg, fs) {
  if (islands) return barZone * barProg * (1 - fs)
  return (border + (barWidth - border) * barProg) * (1 - fs)
}

// Panel area inset on the bar's edge (a gap on both sides of the bar, and one
// gap when it is hidden).
function barInset(islands, border, barWidth, barZone, islandGap, barProg, fs) {
  if (islands) return (islandGap + barZone * barProg) * (1 - fs)
  return (border + (barWidth - border) * barProg) * (1 - fs)
}

// Panel area inset on the non-bar edges.
function edgeInset(islands, border, islandGap, fs) {
  return (islands ? islandGap : border) * (1 - fs)
}

// Extra travel added to a closed drawer's slide so it clears an inset edge.
function hideExtra(islands, inset) {
  return islands ? Math.max(0, inset) : 0
}

// Whether an item of width itemWidth fits centered in a top bar's free middle.
function fitsInline(opts) {
  if (!opts || !opts.islands || opts.barPos !== "top") return false
  if (opts.islandMode !== "sections" && opts.islandMode !== "widgets") return false
  if (!opts.barVisible || !opts.centerFree) return false
  var w = opts.itemWidth
  if (!(w > 0)) return false
  var gap = Math.max(0, opts.gap || 0)
  var leftEdge = (opts.screenWidth - w) / 2
  var rightEdge = leftEdge + w
  return leftEdge >= opts.startReach + gap && rightEdge <= opts.endReach - gap
}

// Translate bar-local island rects [[x, y, w, h], ...] into window coords.
function shiftedRects(rects, ox, oy) {
  if (!rects || !rects.length) return []
  var out = []
  for (var i = 0; i < rects.length; i++) {
    var r = rects[i]
    if (!r) continue
    out.push([r[0] + ox, r[1] + oy, r[2], r[3]])
  }
  return out
}

// Hit test against window-coordinate bar islands, grown to the bar's screen
// edge so throwing the pointer at the edge still hits an island.
function pointInBarIsland(px, py, rects, barPos, width, height) {
  if (!rects || !rects.length) return false
  for (var i = 0; i < rects.length; i++) {
    var r = rects[i]
    if (!r || !(r[2] > 0) || !(r[3] > 0)) continue
    var x0 = r[0], y0 = r[1], x1 = r[0] + r[2], y1 = r[1] + r[3]
    if (barPos === "left") {
      if (x1 > 0 && px >= 0 && px <= x1 && py >= y0 && py <= y1) return true
    } else if (barPos === "right") {
      if (x0 < width && px >= x0 && px <= width && py >= y0 && py <= y1) return true
    } else if (barPos === "top") {
      if (y1 > 0 && px >= x0 && px <= x1 && py >= 0 && py <= y1) return true
    } else if (barPos === "bottom") {
      if (y0 < height && px >= x0 && px <= x1 && py >= y0 && py <= height) return true
    } else {
      if (px >= x0 && px <= x1 && py >= y0 && py <= y1) return true
    }
  }
  return false
}

// Sidebar y and height split with utilities; gap scales with utilities' slide.
function sidebarSplit(ay, ah, uy, uh, uOff, flipV, islandGap) {
  var uGap = Math.max(0, islandGap || 0) * clamp01(1 - uOff)
  if (flipV) {
    var sby = Math.min(ay + ah, uy + uh + uGap)
    return { y: sby, h: Math.max(0, ay + ah - sby) }
  }
  return { y: ay, h: Math.max(0, Math.min(ah, uy - uGap - ay)) }
}

// How far the session drawer shifts away from the edge for an open sidebar.
function sessionShift(sbVis, sbw, sbOff, islandGap) {
  if (!sbVis) return 0
  return (sbw + Math.max(0, islandGap || 0)) * (1 - sbOff)
}

// How far the OSD shifts away from the edge for an open sidebar and/or session.
function osdShift(sbVis, sbw, sbOff, sVis, sw, sOff, islandGap) {
  var g = Math.max(0, islandGap || 0)
  return (sbVis ? (sbw + g) * (1 - sbOff) : 0) + (sVis ? (sw + g) * (1 - sOff) : 0)
}

// A rect grown to the screen edge it floats off, so the pointer crosses no
// dead gap between that edge and it. `edges` is a list of edge names.
function toEdges(r, edges, width, height) {
  var x0 = r[0], y0 = r[1], x1 = r[0] + r[2], y1 = r[1] + r[3]
  if (!(r[2] > 0) || !(r[3] > 0)) return [0, 0, 0, 0]
  if (edges.indexOf("left") >= 0) x0 = Math.min(x0, 0)
  if (edges.indexOf("top") >= 0) y0 = Math.min(y0, 0)
  if (edges.indexOf("right") >= 0) x1 = Math.max(x1, width)
  if (edges.indexOf("bottom") >= 0) y1 = Math.max(y1, height)
  x0 = Math.floor(x0); y0 = Math.floor(y0)
  return [x0, y0, Math.ceil(x1) - x0, Math.ceil(y1) - y0]
}

// The whole strip a bar on `edge` floats in.
function barStrip(edge, depth, width, height) {
  if (edge === "left") return [0, 0, depth, height]
  if (edge === "right") return [width - depth, 0, depth, height]
  if (edge === "top") return [0, 0, width, depth]
  return [0, height - depth, width, depth]
}
