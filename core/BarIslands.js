.pragma library

// The bar's island arithmetic, kept pure so it can be tested (tests/test-bar-islands.js).
// `mode` is Tk.islandMode: "" with islands off, else "unified" | "sections" | "widgets".
// With the mode "" every function answers what the bar computed before islands.

function capPad(pad, small) { return Math.max(pad, small) }

// Padding at the two ends of the bar along it. Islands: the gap to the screen's edge plus what the
// island needs inside (widgets: its padding; else the cap padding).
function vPadding(mode, islandGap, pad, small, large) {
  if (!mode) return large
  return islandGap + (mode === "widgets" ? pad : capPad(pad, small))
}

// Gap between entries of a section.
function gap(mode, widgetGap, pad, medium) {
  return mode === "widgets" ? widgetGap + pad * 2 : medium
}

// Gap between sections: in sections mode two caps and the gap between islands.
function sectionGap(mode, entryGap, cap, islandGap) {
  return mode === "sections" ? 2 * cap + islandGap : entryGap
}

// Whether the window title is sized to its content (and so its section) instead of filling.
function titleSized(mode) { return mode === "sections" || mode === "widgets" }

// Extra length at each end of an entry that makes its cell at least `inner` long (widgets only).
function cellPad(mode, len, inner) {
  return mode === "widgets" ? Math.max(0, (inner - len) / 2) : 0
}
// An entry's cell length: `len`, at least `inner` in widgets mode.
function cell(mode, len, inner) { return len + 2 * cellPad(mode, len, inner) }

// The island round something `len` long that starts at `start` (a `prog` of its fold, 0..1):
// at least `barWidth` long and `pad` clear at each end, centred on it. Whole pixels.
function widgetIsland(start, len, barWidth, pad, prog, slide) {
  const p = prog === undefined ? 1 : Math.max(0, Math.min(1, prog))
  if (p <= 0) return null
  const full = Math.max(barWidth, len / p + 2 * pad)
  const l = full * p
  const mid = start + len / 2 + (slide || 0)
  const a = Math.round(mid - l / 2)
  return { a: a, l: Math.round(mid + l / 2) - a }
}

// A section's island: its extent plus a cap at both ends. Whole pixels.
function sectionIsland(start, len, cap) {
  const a = Math.round(start - cap)
  return { a: a, l: Math.round(start + len + cap) - a }
}

// The one island of the unified bar.
function unifiedIsland(total, islandGap) {
  return { a: Math.round(islandGap), l: Math.round(Math.max(0, total - 2 * islandGap)) }
}

// The room the window title may have: what is left once everything else has its actual length.
function titleRoom(total, fixed, calendar, wsIcons, apps, tray, plugins) {
  return Math.max(0, total - fixed - calendar - wsIcons - apps - tray - plugins)
}

// Island rect [x, y, w, h] from an interval along the bar and the breadth across it.
function rect(vertical, a, l, across) {
  return vertical ? [0, a, across, l] : [a, 0, l, across]
}
