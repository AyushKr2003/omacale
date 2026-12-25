.pragma library

// A fixed set of ids in the user's own order, some of them taken off the
// list: what Settings' list editors (ListEditor.qml) edit for the dashboard's
// tabs and the quick toggles. The fork saves such a list as its entries
// ({ id, enabled }); here the order, the switches and the removed ids are
// apart, so everything that reads one switch (`dashboard.tabs.notes`) goes on
// doing so. Tested by tests/test-list-order.js.

function plain(list) { return list ? Array.prototype.slice.call(list) : [] }

// The saved order repaired: unknown ids and repeats go, missing ones follow in
// the default order.
function order(saved, ids) {
  var out = []
  plain(saved).concat(ids).forEach(function (id) {
    if (ids.indexOf(id) >= 0 && out.indexOf(id) < 0) out.push(id)
  })
  return out
}

// The ones the list shows: all but the removed. One that is on is never off
// the list, since another page's switch can turn it on.
function listed(saved, removed, ids, on) {
  var gone = plain(removed)
  return order(saved, ids).filter(function (id) { return gone.indexOf(id) < 0 || !!(on && on[id]) })
}

// The ones it doesn't, which "Add" offers.
function spare(removed, ids, on) {
  var shown = listed(null, removed, ids, on)
  return ids.filter(function (id) { return shown.indexOf(id) < 0 })
}

// A copy of `list` with the item at `from` dropped at `to`.
function moved(list, from, to) {
  var out = plain(list)
  if (from < 0 || from >= out.length || to < 0 || to >= out.length) return out
  out.splice(to, 0, out.splice(from, 1)[0])
  return out
}

// The whole order once the list reads `shown`; the ones off it stay behind.
function reordered(saved, ids, shown) { return order(plain(shown).concat(order(saved, ids)), ids) }

function without(list, id) { return plain(list).filter(function (x) { return x !== id }) }
