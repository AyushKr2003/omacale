.pragma library

// Pure title comparison math for the bar's active window entry
// (fork modules/bar/components/ActiveWindow.qml), kept here so
// tests/test-title.js runs it under node.

// Banded Levenshtein check: returns true iff the edit distance between
// `first` and `second` strictly exceeds `threshold`. Stops early once
// every cell in a row passes `threshold`.
function levenshteinGreaterThan(first, second, threshold) {
  var a = first === null || first === undefined ? "" : String(first)
  var b = second === null || second === undefined ? "" : String(second)
  var t = threshold
  if (t < 0) return true
  if (Math.abs(a.length - b.length) > t) return true
  if (a === b) return false

  var rows = a.length
  var columns = b.length
  var beyond = t + 1
  var previous = new Array(columns + 1)
  var current = new Array(columns + 1)
  var i, j

  for (j = 0; j <= columns; j++) {
    previous[j] = j <= t ? j : beyond
    current[j] = beyond
  }

  for (i = 1; i <= rows; i++) {
    var start = Math.max(1, i - t)
    var end = Math.min(columns, i + t)

    current[0] = Math.min(i, beyond)
    if (start > 1) current[start - 1] = beyond

    var minDistance = current[0]
    for (j = start; j <= end; j++) {
      var cost = a[i - 1] === b[j - 1] ? 0 : 1
      var d = Math.min(current[j - 1] + 1, previous[j] + 1, previous[j - 1] + cost)
      current[j] = d
      if (d < minDistance) minDistance = d
    }

    if (minDistance > t) return true
    if (end < columns) current[end + 1] = beyond

    var swap = previous
    previous = current
    current = swap
  }

  return previous[columns] > t
}
