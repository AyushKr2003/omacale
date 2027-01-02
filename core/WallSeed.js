.pragma library

// The seed colour of a picture: what Caelestia's dynamic scheme takes from the
// wallpaper. Material's way (material-color-utilities' quantize + Score) in
// the CIELAB LCh that Colours.qml builds its palettes in: the pixels are
// clustered, and the winning cluster is the one whose hue covers much of the
// picture and is colourful enough to carry a scheme.
// Plain JS with no Qt (node tests/test-wall-seed.js).

var CLUSTERS = 48
var ROUNDS = 6
// Score's own numbers (score.ts), its chroma ones 10% up: LCh runs hotter than HCT.
var TARGET_CHROMA = 53
var MIN_CHROMA = 5.5
var MIN_SHARE = 0.01

function lin(c) { return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4) }
function f(t) { return t > 216 / 24389 ? Math.cbrt(t) : (24389 / 27 * t + 16) / 116 }

function toLab(r, g, b) {
  r = lin(r / 255); g = lin(g / 255); b = lin(b / 255)
  var fx = f((0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047)
  var fy = f(0.2126729 * r + 0.7151522 * g + 0.0721750 * b)
  var fz = f((0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883)
  return [116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)]
}

// RGBA bytes -> the averages of a 16-step-per-channel histogram, biggest first:
// [{ n, rgb, lab }]. Transparent pixels don't count.
function histogram(data) {
  var bins = {}, out = []
  for (var i = 0; i + 3 < data.length; i += 4) {
    if (data[i + 3] < 128) continue
    var r = data[i], g = data[i + 1], b = data[i + 2]
    var key = (r >> 4) << 8 | (g >> 4) << 4 | b >> 4
    var bin = bins[key]
    if (!bin) { bin = bins[key] = { key: key, n: 0, r: 0, g: 0, b: 0 }; out.push(bin) }
    bin.n++; bin.r += r; bin.g += g; bin.b += b
  }
  out.sort(function (a, b) { return b.n - a.n || a.key - b.key })
  return out.map(function (x) {
    var rgb = [x.r / x.n, x.g / x.n, x.b / x.n]
    return { n: x.n, rgb: rgb, lab: toLab(rgb[0], rgb[1], rgb[2]) }
  })
}

// k-means over the histogram, started from its biggest bins, so the same
// picture always gives the same clusters.
function clusters(bins) {
  var cs = bins.slice(0, CLUSTERS).map(function (b) { return { lab: b.lab, rgb: b.rgb, n: b.n } })
  for (var round = 0; round < ROUNDS; round++) {
    var sums = cs.map(function () { return [0, 0, 0, 0] })
    for (var i = 0; i < bins.length; i++) {
      var p = bins[i], best = 0, dist = Infinity
      for (var k = 0; k < cs.length; k++) {
        var q = cs[k].lab, dl = p.lab[0] - q[0], da = p.lab[1] - q[1], db = p.lab[2] - q[2]
        var d = dl * dl + da * da + db * db
        if (d < dist) { dist = d; best = k }
      }
      var s = sums[best]
      s[0] += p.n; s[1] += p.rgb[0] * p.n; s[2] += p.rgb[1] * p.n; s[3] += p.rgb[2] * p.n
    }
    var next = []
    for (var j = 0; j < sums.length; j++) {
      var t = sums[j]
      if (!t[0]) continue
      var rgb = [t[1] / t[0], t[2] / t[0], t[3] / t[0]]
      next.push({ n: t[0], rgb: rgb, lab: toLab(rgb[0], rgb[1], rgb[2]) })
    }
    cs = next
  }
  return cs
}

// RGBA bytes -> "#rrggbb", or "" for a picture with no colour to speak of
// (a grey one, an empty one): the caller falls back to the theme's accent.
function fromPixels(data) {
  var cs = clusters(histogram(data)), total = 0, hues = [], i, d
  for (i = 0; i < 360; i++) hues.push(0)
  for (i = 0; i < cs.length; i++) {
    var c = cs[i]
    c.chroma = Math.sqrt(c.lab[1] * c.lab[1] + c.lab[2] * c.lab[2])
    c.hue = Math.floor((Math.atan2(c.lab[2], c.lab[1]) * 180 / Math.PI + 360) % 360)
    total += c.n
    hues[c.hue] += c.n
  }
  var best = null, top = -Infinity
  for (i = 0; i < cs.length; i++) {
    var x = cs[i], share = 0
    for (d = -14; d <= 15; d++) share += hues[(x.hue + d + 360) % 360]
    share /= total
    if (x.chroma < MIN_CHROMA || share <= MIN_SHARE) continue
    var score = share * 70 + (x.chroma - TARGET_CHROMA) * (x.chroma < TARGET_CHROMA ? 0.1 : 0.3)
    if (score > top) { top = score; best = x }
  }
  if (!best) return ""
  return "#" + best.rgb.map(function (v) { return ("0" + Math.round(v).toString(16)).slice(-2) }).join("")
}
