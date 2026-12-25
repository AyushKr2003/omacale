.pragma library

// Pure colour tuning engine for the Omarchy palette (no Qt types: "#rrggbb"
// strings in and out). Runs under both QML and Node.
//
// CIELAB LCh helpers mirror Colours.qml's toLch / lchToRgb / gamut reduction.

var DEFAULTS = {
  panel: 0.5,
  tint: 0.25,
  soft: 0.3,
  // How far transparent panels are taken back to opaque (Colours.trBase).
  solid: 0,
  accent: "",
  second: "match"
}

var VALID_SECOND = { match: true, contrast: true, theme: true }
var HEX_RE = /^#[0-9a-fA-F]{6}$/

function clamp(v, lo, hi) {
  return v < lo ? lo : v > hi ? hi : v
}

function clamp01(v) {
  return clamp(v, 0, 1)
}

function normHue(h) {
  var x = h % 360
  return x < 0 ? x + 360 : x
}

function hueDiff(a, b) {
  var d = Math.abs(normHue(a) - normHue(b))
  return d > 180 ? 360 - d : d
}

function isHex(s) {
  return typeof s === "string" && HEX_RE.test(s)
}

function normHex(s, fallback) {
  return isHex(s) ? s.toLowerCase() : fallback
}

function unitOr(v, fallback) {
  if (typeof v !== "number" || !isFinite(v)) return fallback
  return clamp01(v)
}

function normalise(tune) {
  var src = (tune && typeof tune === "object" && !Array.isArray(tune)) ? tune : {}
  var acc = ""
  if (typeof src.accent === "string") {
    var trimmed = src.accent.trim()
    if (HEX_RE.test(trimmed)) acc = trimmed.toLowerCase()
  }
  var sec = (typeof src.second === "string" && VALID_SECOND[src.second]) ? src.second : DEFAULTS.second
  return {
    panel: unitOr(src.panel, DEFAULTS.panel),
    tint: unitOr(src.tint, DEFAULTS.tint),
    soft: unitOr(src.soft, DEFAULTS.soft),
    solid: unitOr(src.solid, DEFAULTS.solid),
    accent: acc,
    second: sec
  }
}

// ------------------------------------------------------------ colour maths
function lin(c) { return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4) }
function gam(c) { return c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055 }
function fLab(t) { return t > 216 / 24389 ? Math.cbrt(t) : (24389 / 27 * t + 16) / 116 }
function fLabInv(t) { return t * t * t > 216 / 24389 ? t * t * t : (116 * t - 16) / (24389 / 27) }

function hexToRgb(h) {
  var s = normHex(h, "#000000")
  return [
    parseInt(s.slice(1, 3), 16) / 255,
    parseInt(s.slice(3, 5), 16) / 255,
    parseInt(s.slice(5, 7), 16) / 255
  ]
}

function byteHex(n) {
  var v = Math.round(clamp(n, 0, 1) * 255)
  return (v < 16 ? "0" : "") + v.toString(16)
}

function rgbToHex(r, g, b) {
  return "#" + byteHex(r) + byteHex(g) + byteHex(b)
}

function toLch(c) {
  var rgb = typeof c === "string" ? hexToRgb(c) : c
  var r = lin(rgb[0]), g = lin(rgb[1]), b = lin(rgb[2])
  var x = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047
  var y = (0.2126729 * r + 0.7151522 * g + 0.0721750 * b)
  var z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883
  var fx = fLab(x), fy = fLab(y), fz = fLab(z)
  var L = 116 * fy - 16, A = 500 * (fx - fy), B = 200 * (fy - fz)
  return { l: L, c: Math.sqrt(A * A + B * B), h: (Math.atan2(B, A) * 180 / Math.PI + 360) % 360 }
}

function lchToRgb(L, C, h) {
  var hr = h * Math.PI / 180
  var A = C * Math.cos(hr), B = C * Math.sin(hr)
  var fy = (L + 16) / 116, fx = fy + A / 500, fz = fy - B / 200
  var x = fLabInv(fx) * 0.95047, y = L > 8 ? fy * fy * fy : L / (24389 / 27), z = fLabInv(fz) * 1.08883
  return [
    3.2404542 * x - 1.5371385 * y - 0.4985314 * z,
    -0.9692660 * x + 1.8760108 * y + 0.0415560 * z,
    0.0556434 * x - 0.2040259 * y + 1.0572252 * z
  ]
}

function inGamut(v) {
  return v[0] >= -1e-4 && v[0] <= 1.0001 && v[1] >= -1e-4 && v[1] <= 1.0001 && v[2] >= -1e-4 && v[2] <= 1.0001
}

function lchToHex(L, C, h) {
  var t = clamp(L, 0, 100)
  if (t <= 0) return "#000000"
  if (t >= 100) return "#ffffff"
  var ch = Math.max(0, C)
  var hue = normHue(h)
  var v = lchToRgb(t, ch, hue)
  if (!inGamut(v)) {
    var lo = 0, hi = ch
    for (var i = 0; i < 18; i++) {
      var mid = (lo + hi) / 2
      if (inGamut(lchToRgb(t, mid, hue))) lo = mid
      else hi = mid
    }
    v = lchToRgb(t, lo, hue)
  }
  return rgbToHex(
    gam(Math.max(0, v[0])),
    gam(Math.max(0, v[1])),
    gam(Math.max(0, v[2]))
  )
}

function relLum(hex) {
  var rgb = hexToRgb(hex)
  return 0.2126 * lin(rgb[0]) + 0.7152 * lin(rgb[1]) + 0.0722 * lin(rgb[2])
}

function contrast(a, b) {
  var la = relLum(a), lb = relLum(b)
  return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05)
}

// Adjust lightness of (targetL, targetC, targetH) until contrast against every
// background hex in `bgs` is >= minRatio. Tries moving darker or lighter;
// picks the requested direction if it can reach minRatio, else the other.
function ensureContrast(lch, bgs, minRatio, preferLighter) {
  var list = Array.isArray(bgs) ? bgs : [bgs]
  function minCR(hex) {
    var m = Infinity
    for (var i = 0; i < list.length; i++) {
      var cr = contrast(hex, list[i])
      if (cr < m) m = cr
    }
    return m
  }
  var base = lchToHex(lch.l, lch.c, lch.h)
  if (minCR(base) >= minRatio) return base

  function search(dir) {
    var lo = lch.l, hi = dir > 0 ? 100 : 0
    var extreme = dir > 0 ? "#ffffff" : "#000000"
    if (minCR(extreme) < minRatio) return null
    var best = extreme
    for (var i = 0; i < 16; i++) {
      var mid = (lo + hi) / 2
      var hex = lchToHex(mid, lch.c, lch.h)
      if (minCR(hex) >= minRatio) {
        best = hex
        hi = mid
      } else {
        lo = mid
      }
    }
    return best
  }

  var first = search(preferLighter ? 1 : -1)
  if (first) return first
  var second = search(preferLighter ? -1 : 1)
  if (second) return second
  return preferLighter ? "#ffffff" : "#000000"
}

function mix(a, b, f) {
  return a + (b - a) * f
}

function makeAccentPair(accentLch, isLight, neutralHue, minRatio) {
  var h = accentLch.h
  var c = accentLch.c
  var mainHex = lchToHex(accentLch.l, c, h)
  var mainL = toLch(mainHex).l
  var mainDark = relLum(mainHex) < 0.18
  var onHex = ensureContrast(
    { l: mainDark ? Math.min(96, mainL + 56) : Math.max(14, mainL - 53), c: c, h: h },
    mainHex, minRatio, mainDark
  )

  var contL, onContL, contC, onContC
  if (!isLight) {
    contL = mainL >= 55 ? clamp(mainL - 45, 22, 42) : clamp(mainL - 12, 18, 34)
    contC = c
    onContL = clamp(contL + 55, 82, 95)
    onContC = Math.min(c, 16)
  } else {
    contL = clamp(90, 86, 94)
    contC = Math.min(c, 24)
    onContL = clamp(16, 10, 26)
    onContC = Math.min(c, 28)
  }
  var contHex = lchToHex(contL, contC, h)
  var contDark = relLum(contHex) < 0.18
  var onContHex = ensureContrast(
    { l: onContL, c: onContC, h: h },
    contHex, minRatio, contDark
  )
  return { main: mainHex, on: onHex, container: contHex, onContainer: onContHex }
}

// Contrast hue choice for second === "contrast":
// Split-complementary (+150 deg, inside [+60, +180]) separates strongly from
// the accent without the harsh clash of a direct 180 deg complement. If that
// lands too close to error red (hue ~25 deg), shift to triadic (+120 deg) so
// tertiary never reads like an error state.
function contrastHue(primaryH) {
  var cand = normHue(primaryH + 150)
  if (hueDiff(cand, 25) < 22) cand = normHue(primaryH + 120)
  return cand
}

function auto(input, wallLuminance) {
  var inp = input && typeof input === "object" ? input : {}
  var bg = normHex(inp.bg, inp.light ? "#eff1f5" : "#121212")
  var acc = normHex(inp.accent, "#7aa2f7")
  var bgLch = toLch(bg)
  var accLch = toLch(acc)
  var wl = unitOr(wallLuminance, 0)

  // Darker panels over brighter wallpapers; Thought (wl 0..1) stays near its
  // hand-made surface L* of ~1.65.
  var panel = clamp01(0.65 + 0.32 * wl)
  // More softness for more saturated accents.
  var soft = clamp01((accLch.c - 18) / 55)
  // See-through panels over a bright wallpaper wash out whatever their colour.
  var solid = inp.light ? 0 : clamp((wl - 0.22) * 2.2, 0, 0.8)
  // Low tint following the background's chroma when it has any.
  var tint = bgLch.c >= 2 ? clamp(0.18 + Math.min(bgLch.c, 12) * 0.015, 0.18, 0.36) : 0.15
  // Keep the theme's magenta as second accent when it is distinct from accent.
  var second = "match"
  if (isHex(inp.magenta)) {
    var mLch = toLch(inp.magenta)
    if (mLch.c >= 8 && hueDiff(mLch.h, accLch.h) >= 12) second = "theme"
  }

  function r2(v) { return Math.round(v * 100) / 100 }
  return normalise({ panel: r2(panel), tint: r2(tint), soft: r2(soft), solid: r2(solid), accent: "", second: second })
}

function roles(input, tune) {
  var inp = input && typeof input === "object" ? input : {}
  var isLight = !!inp.light
  var bgHex = normHex(inp.bg, isLight ? "#eff1f5" : "#121212")
  var fgHex = normHex(inp.fg, isLight ? "#4c4f69" : "#e4edf8")
  var t = normalise(tune)

  var accHex = t.accent ? t.accent : normHex(inp.accent, isLight ? "#1e66f5" : "#7aa2f7")
  var bgLch = toLch(bgHex)
  var fgLch = toLch(fgHex)
  var accLch = toLch(accHex)

  // Neutral surface hue: background's hue when it has real chroma, else accent's.
  var surfH = bgLch.c >= 2 ? bgLch.h : (accLch.c >= 2 ? accLch.h : 0)
  var primH = accLch.c >= 1 ? accLch.h : surfH

  var out = {}
  var surfaceL, tintC

  if (!isLight) {
    // panel=0 keeps surface at bg's own lightness; panel=1 drops to ~1.5.
    var darkBase = Math.max(0, bgLch.l)
    surfaceL = mix(darkBase, 1.5, t.panel)
    // tint=0 -> neutral grey; scales gently with elevation like Thought.
    tintC = t.tint * 12

    var cAt = function(scale) { return tintC * scale }
    out.surface = lchToHex(surfaceL, cAt(0.45), surfH)
    out.surfaceDim = lchToHex(surfaceL, cAt(0.45), surfH)
    // Steps above surface match Thought's reference and remain distinguishable at panel=1.
    out.surfaceContainerLowest = surfaceL <= 2.0 ? "#000000" : lchToHex(Math.max(0, surfaceL - 1.65), cAt(0.25), surfH)
    out.surfaceContainerLow = lchToHex(surfaceL + 0.8, cAt(0.58), surfH)
    out.surfaceContainer = lchToHex(surfaceL + 2.0, cAt(0.72), surfH)
    out.surfaceContainerHigh = lchToHex(surfaceL + 3.3, cAt(0.88), surfH)
    out.surfaceContainerHighest = lchToHex(surfaceL + 4.5, cAt(1.0), surfH)
    out.surfaceVariant = out.surfaceContainerHighest
    out.surfaceBright = lchToHex(surfaceL + 5.5, cAt(1.18), surfH)

    var onSurfL = clamp(fgLch.l > 70 ? mix(fgLch.l, 91, 0.5) : 91, 86, 97)
    var textCScale = t.tint <= 0.001 ? 0 : clamp(t.tint / 0.27, 0.25, 1.4)
    var onSurfC = Math.min(fgLch.c > 0 ? fgLch.c : 6, 8) * textCScale
    var onSurfVarC = Math.min(8, 7.4 * textCScale)
    var outlineC = Math.min(10, 8.4 * textCScale)
    var outlineVarC = Math.min(12, 10.4 * textCScale)

    var allSurfaces = [
      out.surface, out.surfaceDim, out.surfaceBright,
      out.surfaceContainerLowest, out.surfaceContainerLow, out.surfaceContainer,
      out.surfaceContainerHigh, out.surfaceContainerHighest, out.surfaceVariant
    ]
    out.onSurface = ensureContrast({ l: onSurfL, c: onSurfC, h: surfH }, allSurfaces, 7, true)
    out.onSurfaceVariant = ensureContrast({ l: 70, c: onSurfVarC, h: surfH }, allSurfaces, 4.5, true)
    out.outline = lchToHex(49.5, outlineC, surfH)
    out.outlineVariant = lchToHex(30.6, outlineVarC, surfH)
  } else {
    // Light theme: panel moves surfaces gently from theme bg towards white.
    var lightBase = clamp(bgLch.l, 80, 99)
    surfaceL = mix(lightBase, 98.5, t.panel * 0.85)
    tintC = t.tint * 8

    var lcAt = function(scale) { return tintC * scale }
    out.surface = lchToHex(surfaceL, lcAt(0.45), surfH)
    out.surfaceDim = lchToHex(clamp(surfaceL - 9, 70, 94), lcAt(0.75), surfH)
    out.surfaceBright = lchToHex(Math.min(100, surfaceL + 1.5), lcAt(0.3), surfH)
    out.surfaceContainerLowest = "#ffffff"
    out.surfaceContainerLow = lchToHex(clamp(surfaceL - 1.5, 76, 98), lcAt(0.55), surfH)
    out.surfaceContainer = lchToHex(clamp(surfaceL - 3.2, 74, 96.5), lcAt(0.68), surfH)
    out.surfaceContainerHigh = lchToHex(clamp(surfaceL - 5.0, 72, 95), lcAt(0.82), surfH)
    out.surfaceContainerHighest = lchToHex(clamp(surfaceL - 7.0, 70, 93), lcAt(0.95), surfH)
    out.surfaceVariant = out.surfaceContainerHighest

    var lTextCScale = t.tint <= 0.001 ? 0 : clamp(t.tint / 0.25, 0.25, 1.3)
    var lAllSurfaces = [
      out.surface, out.surfaceDim, out.surfaceBright,
      out.surfaceContainerLowest, out.surfaceContainerLow, out.surfaceContainer,
      out.surfaceContainerHigh, out.surfaceContainerHighest, out.surfaceVariant
    ]
    var lOnSurfL = clamp(fgLch.l < 40 ? fgLch.l : 18, 8, 30)
    out.onSurface = ensureContrast({ l: lOnSurfL, c: Math.min(fgLch.c, 8) * lTextCScale, h: surfH }, lAllSurfaces, 7, false)
    out.onSurfaceVariant = ensureContrast({ l: 34, c: 7 * lTextCScale, h: surfH }, lAllSurfaces, 4.5, false)
    out.outline = lchToHex(52, 8 * lTextCScale, surfH)
    out.outlineVariant = lchToHex(78, 8 * lTextCScale, surfH)
  }

  // Primary: soft moves from accent's own (L, C) at 0 to pastel (L ~80, C ~20)
  // at 1 on dark themes; light themes keep accents dark enough (~tone 40).
  var primL, primC
  if (!isLight) {
    primL = mix(accLch.l, 80, t.soft)
    primC = mix(accLch.c, 20, t.soft)
  } else {
    primL = mix(Math.min(accLch.l, 48), 40, Math.max(t.soft, 0.35))
    primC = mix(Math.max(accLch.c, 20), 32, t.soft)
  }
  var primHex = ensureContrast({ l: primL, c: primC, h: primH }, out.surface, 4.5, !isLight)
  var primAdj = toLch(primHex)
  var prim = makeAccentPair(primAdj, isLight, surfH, 4.5)
  out.primary = prim.main
  out.onPrimary = prim.on
  out.primaryContainer = prim.container
  out.onPrimaryContainer = prim.onContainer

  // Secondary: same hue, lower chroma.
  var secC = primAdj.c * 0.58
  var secL = primAdj.l
  var secHex = lchToHex(secL, secC, primH)
  if (!isLight) {
    var secOn = ensureContrast({ l: clamp(secL - 53, 12, 36), c: secC, h: primH }, secHex, 4.5, false)
    var secContL = clamp(secL - 55, 18, 30)
    var secContHex = lchToHex(secContL, secC, primH)
    var secOnCont = ensureContrast({ l: clamp(secContL + 52.4, 70, 92), c: secC, h: primH }, secContHex, 4.5, true)
    out.secondary = secHex
    out.onSecondary = secOn
    out.secondaryContainer = secContHex
    out.onSecondaryContainer = secOnCont
  } else {
    var lSec = makeAccentPair({ l: secL, c: secC, h: primH }, true, surfH, 4.5)
    out.secondary = lSec.main
    out.onSecondary = lSec.on
    out.secondaryContainer = lSec.container
    out.onSecondaryContainer = lSec.onContainer
  }

  // Tertiary: match (+30), contrast (+150 split-comp, or +120 near red), or theme's magenta.
  if (t.second === "theme" && isHex(inp.magenta)) {
    var mLch = toLch(inp.magenta)
    var mH = mLch.c >= 1 ? mLch.h : normHue(primH + 30)
    if (!isLight) {
      var mContL = mix(mLch.l, 80, t.soft)
      var mContC = mix(mLch.c, 22, t.soft)
      if (mContL >= 65) {
        // Pastel magenta (like Thought's #d9cafb): container holds magenta,
        // tertiary lifts slightly above it.
        var tcHex = lchToHex(mContL, mContC, mH)
        var tMainHex = lchToHex(Math.min(94, mContL + 5), mContC * 0.75, mH)
        var tMainL = toLch(tMainHex).l
        var tcL = toLch(tcHex).l
        out.tertiary = tMainHex
        out.onTertiary = ensureContrast({ l: clamp(tMainL - 55, 16, 40), c: mContC, h: mH }, tMainHex, 4.5, false)
        out.tertiaryContainer = tcHex
        out.onTertiaryContainer = ensureContrast({ l: clamp(tcL - 53.7, 14, 38), c: mContC, h: mH }, tcHex, 4.5, false)
      } else {
        var mt = makeAccentPair({ l: mContL, c: mContC, h: mH }, false, surfH, 4.5)
        out.tertiary = mt.main
        out.onTertiary = mt.on
        out.tertiaryContainer = mt.container
        out.onTertiaryContainer = mt.onContainer
      }
    } else {
      var lt = makeAccentPair({ l: clamp(mix(mLch.l, 40, Math.max(t.soft, 0.35)), 24, 48), c: mix(mLch.c, 28, t.soft), h: mH }, true, surfH, 4.5)
      out.tertiary = lt.main
      out.onTertiary = lt.on
      out.tertiaryContainer = lt.container
      out.onTertiaryContainer = lt.onContainer
    }
  } else {
    var terH = t.second === "contrast" ? contrastHue(primH) : normHue(primH + 30)
    var ter = makeAccentPair({ l: primAdj.l, c: Math.max(primAdj.c, isLight ? 24 : 18), h: terH }, isLight, surfH, 4.5)
    out.tertiary = ter.main
    out.onTertiary = ter.on
    out.tertiaryContainer = ter.container
    out.onTertiaryContainer = ter.onContainer
  }

  // Error: keeps urgent's hue when it is clearly red; otherwise stays red (h 25).
  var errSrc = isHex(inp.urgent) ? toLch(inp.urgent) : { l: 65, c: 58, h: 25 }
  var isReddish = errSrc.c >= 18 && (errSrc.h <= 55 || errSrc.h >= 335)
  var errH = isReddish ? errSrc.h : 25
  var errBaseC = isReddish ? errSrc.c : 58
  var errC = mix(errBaseC, Math.min(errBaseC, 42), t.soft * 0.35)
  errC = Math.max(errC, 34)
  var errL = isLight ? clamp(mix(errSrc.l, 40, 0.5), 32, 46) : clamp(mix(errSrc.l, 68, 0.3), 60, 76)
  var err = makeAccentPair({ l: errL, c: errC, h: errH }, isLight, surfH, 4.5)
  out.error = err.main
  out.onError = err.on
  out.errorContainer = err.container
  out.onErrorContainer = err.onContainer

  // Success: keeps theme green's hue (fallback 145 deg), softened gently by soft.
  var sucSrc = isHex(inp.green) ? toLch(inp.green) : { l: 80, c: 22, h: 145 }
  var sucH = sucSrc.c >= 4 ? sucSrc.h : 145
  var sucBaseC = sucSrc.c >= 4 ? sucSrc.c : 22
  var sucC = mix(sucBaseC, Math.min(sucBaseC, 18), t.soft * 0.55)
  var sucL = isLight ? clamp(mix(sucSrc.l, 40, 0.5), 30, 46) : clamp(mix(sucSrc.l, 80, 0.35), 72, 84)
  var suc = makeAccentPair({ l: sucL, c: sucC, h: sucH }, isLight, surfH, 4.5)
  out.success = suc.main
  out.onSuccess = suc.on
  out.successContainer = suc.container
  out.onSuccessContainer = suc.onContainer

  // Inverse roles.
  out.inversePrimary = lchToHex(isLight ? 80 : 40, primAdj.c, primH)
  out.inverseSurface = out.onSurface
  out.inverseOnSurface = lchToHex(isLight ? 95 : 20, tintC * 0.4, surfH)

  return out
}
