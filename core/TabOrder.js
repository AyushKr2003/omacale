.pragma library

// The dashboard's tabs and their saved order (dashboard.tabOrder,
// dashboard.tabs.*). Shared by Dashboard.qml and DashboardTabs.qml; tested
// by tests/test-tab-order.js.

var IDS = ["dashboard", "media", "performance", "weather", "focus", "notes"]
var DEFAULTS = { dashboard: true, media: true, performance: true, weather: true, focus: false, notes: false }

// Repair a saved order: drop unknown ids and repeats, append missing ones in
// the default order.
function order(saved) {
  var out = []
  var list = saved ? Array.prototype.slice.call(saved) : []
  for (var i = 0; i < list.length; i++) {
    var id = list[i]
    if (IDS.indexOf(id) >= 0 && out.indexOf(id) < 0) out.push(id)
  }
  for (var j = 0; j < IDS.length; j++)
    if (out.indexOf(IDS[j]) < 0) out.push(IDS[j])
  return out
}

// Enabled tab ids in display order; always returns at least one tab.
function enabled(saved, toggles) {
  var ord = order(saved)
  var out = []
  for (var i = 0; i < ord.length; i++)
    if (toggles && toggles[ord[i]]) out.push(ord[i])
  return out.length ? out : [IDS[0]]
}

// `order` with `id` moved one place up (-1) or down (+1), clamped to the ends.
function moved(saved, id, by) {
  var o = order(saved)
  var i = o.indexOf(id), j = i + by
  if (i < 0 || j < 0 || j >= o.length) return o
  o[i] = o[j]; o[j] = id
  return o
}
