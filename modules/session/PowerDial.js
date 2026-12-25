.pragma library

// Pure geometry, layout, and action-list helpers for the radial power dial.
// Angles are measured counterclockwise from the primary horizontal axis of the
// dial (0 = horizontal, 90 = vertical) in the bottom-left reference frame.

var META = {
  logout: { title: "Logout", shape: "cookie6", dangerous: false, confirmable: false },
  shutdown: { title: "Shutdown", shape: "softBurst", dangerous: true, confirmable: true },
  hibernate: { title: "Hibernate", shape: "clover4", dangerous: false, confirmable: false },
  suspend: { title: "Suspend", shape: "cookie7", dangerous: false, confirmable: false },
  reboot: { title: "Reboot", shape: "sunny", dangerous: false, confirmable: true },
  lock: { title: "Lock", shape: "gem", dangerous: false, confirmable: false },
  screensaver: { title: "Screensaver", shape: "pentagon", dangerous: false, confirmable: false }
}

// Angles for N actions, matching the fork's Dial.buildActions:
// 4 actions use the tuned [75, 55, 32, 9] layout; 1 sits at 45;
// all other counts spread evenly from 78 down to 8.
function anglesFor(count) {
  if (count <= 0) return []
  if (count === 1) return [45]
  if (count === 4) return [75, 55, 32, 9]
  var out = []
  var step = 70 / (count - 1)
  for (var i = 0; i < count; i++) out.push(78 - i * step)
  return out
}

function isConfirmable(id) {
  return id === "shutdown" || id === "reboot"
}

function titleFor(id, sleepKind) {
  if (id === "hibernate") return sleepKind === "suspend" ? "Suspend" : "Hibernate"
  return META[id] ? META[id].title : String(id || "Action")
}

function shapeFor(id, sleepKind) {
  if (id === "hibernate") return sleepKind === "suspend" ? META.suspend.shape : META.hibernate.shape
  return META[id] ? META[id].shape : "cookie9"
}

// Build ordered dial actions from SessionItems.js (excluding "gif").
// Respects user order, hidden items, extraButtons, custom icons/commands,
// and Omarchy's sleep guards (sleepKind === "" hides hibernate/suspend).
function buildActions(cfg, sleepKind, items) {
  if (!items || !cfg) return []
  var ordered = items.order(cfg.order)
  var ids = []
  for (var i = 0; i < ordered.length; i++) {
    var id = ordered[i]
    if (id === "gif") continue
    if (!items.shown(id, cfg)) continue
    if (id === "hibernate" && sleepKind === "") continue
    ids.push(id)
  }
  var angles = anglesFor(ids.length)
  var out = []
  for (var j = 0; j < ids.length; j++) {
    var key = ids[j]
    var dangerous = key === "shutdown"
    out.push({
      id: key,
      title: titleFor(key, sleepKind),
      icon: items.icon(key, cfg, sleepKind),
      shape: shapeFor(key, sleepKind),
      angle: angles[j],
      dangerous: dangerous,
      confirmable: isConfirmable(key),
      command: items.command(key, cfg, sleepKind)
    })
  }
  return out
}

function angleAt(x, y) {
  return Math.atan2(-y, x) * 180 / Math.PI
}

// Return the index of the nearest action for local coordinates (x, y) already
// mirrored into the bottom-left reference frame (x right, y down from origin).
function selectionAt(x, y, scale, actionsList) {
  if (!(scale > 0)) return -1
  if (!actionsList || actionsList.length === 0) return -1
  var radius = Math.sqrt(x * x + y * y) / scale
  if (radius < 64) return -1
  var angle = angleAt(x, y)
  if (angle < 0 || angle > 90) return -1
  var nearest = -1
  var best = Infinity
  for (var i = 0; i < actionsList.length; i++) {
    var d = Math.abs(angle - actionsList[i].angle)
    if (d < best) {
      nearest = i
      best = d
    }
  }
  return nearest
}

// Corner and mirror flags for each bar edge:
// left -> bottom-left, right -> bottom-right, top -> top-right, bottom -> bottom-right.
function cornerFor(barPos) {
  var pos = barPos || "left"
  return {
    corner: pos === "left" ? "bottom-left" : pos === "top" ? "top-right" : "bottom-right",
    horizontal: pos === "top" || pos === "bottom",
    flipX: pos === "right" || pos === "top" || pos === "bottom",
    flipY: pos === "top"
  }
}

// Mirror a screen-space offset from the dial origin into the bottom-left
// reference frame expected by selectionAt / angleAt.
function toDialSpace(dx, dy, barPos) {
  var c = cornerFor(barPos)
  return { x: c.flipX ? -dx : dx, y: c.flipY ? -dy : dy }
}

// Default corner origin: rail centre, 32 reference units from the corner end.
function defaultOrigin(barPos, width, height, railWidth, unit) {
  var u = unit > 0 ? unit : 1
  if (barPos === "right") return { x: width - railWidth / 2, y: height - 32 * u }
  if (barPos === "top") return { x: width - 32 * u, y: railWidth / 2 }
  if (barPos === "bottom") return { x: width - 32 * u, y: height - railWidth / 2 }
  return { x: railWidth / 2, y: height - 32 * u }
}

// Choose the dial centre: the power button's centre only when visible and
// within ~70 reference px of that corner along the bar; otherwise default.
function dialOrigin(barPos, width, height, railWidth, unit, powerRect, powerShown) {
  var u = unit > 0 ? unit : 1
  var fallback = defaultOrigin(barPos, width, height, railWidth, u)
  if (!powerShown || !powerRect || !(powerRect.width > 0) || !(powerRect.height > 0))
    return { x: fallback.x, y: fallback.y, anchored: false }
  var cx = powerRect.x + powerRect.width / 2
  var cy = powerRect.y + powerRect.height / 2
  var horiz = barPos === "top" || barPos === "bottom"
  var distFromEnd = horiz ? (width - cx) : (height - cy)
  if (distFromEnd >= 0 && distFromEnd <= 70 * u)
    return { x: cx, y: cy, anchored: true }
  return { x: fallback.x, y: fallback.y, anchored: false }
}

// Reference canvas vertical placement: offset from the screen's vertical
// centre in 1200-high reference px so the centre column scales as one group.
function centerOffsetY(frac, canvasHeight) {
  return canvasHeight / 2 + (frac - 0.5) * 1200
}
