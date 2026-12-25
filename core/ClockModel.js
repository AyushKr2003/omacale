.pragma library

// Pure logic for the desktop clock styles (angles, pixel digit layout, date
// strings, colour role and shape mapping). Kept free of Qt types so Node can
// test it directly (tests/test-clock.js).

var STYLES = ["classic", "cookie", "pixel", "stacked", "smooth"]
var VALID_POSITIONS = [
  "top-left", "top-center", "top-right",
  "middle-left", "middle-center", "middle-right",
  "bottom-left", "bottom-center", "bottom-right"
]

var COOKIE_SHAPES = {
  Cookie9Sided: "cookie9",
  Cookie12Sided: "cookie12",
  Cookie7Sided: "cookie7",
  Cookie6Sided: "cookie6",
  Cookie4Sided: "cookie4",
  Puffy: "puffy",
  Sunny: "sunny",
  VerySunny: "verySunny",
  SoftBurst: "softBurst",
  Circle: "circle",
  Pill: "pill",
  Clover4Leaf: "clover4",
  Clover8Leaf: "clover8",
  Flower: "flower",
  Gem: "gem",
  Heart: "heart",
  Ghostish: "ghostish",
  ClamShell: "clamShell",
  Bun: "bun",
  Square: "square",
  Diamond: "diamond",
  Pentagon: "pentagon",
  Arch: "arch"
}

var VALID_ROLES = [
  "primary", "primaryContainer",
  "secondary", "secondaryContainer",
  "tertiary", "tertiaryContainer",
  "surface", "onSurface", "inverseSurface", "inverseOnSurface"
]

var DAYS_SHORT = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
var MONTHS_SHORT = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

function resolveStyle(style) {
  return STYLES.indexOf(style) >= 0 ? style : "classic"
}

function resolveCookieShape(name) {
  return COOKIE_SHAPES[String(name || "")] || "cookie9"
}

function pad2(n) {
  var v = Math.floor(Math.max(0, Number(n) || 0))
  return (v < 10 ? "0" : "") + v
}

function hourValue(hour24, is12Hour) {
  var h = ((Math.floor(Number(hour24) || 0) % 24) + 24) % 24
  return is12Hour ? (h % 12 || 12) : h
}

function hourDigits(hour24, is12Hour) {
  return pad2(hourValue(hour24, is12Hour))
}

function meridian(hour24) {
  var h = ((Math.floor(Number(hour24) || 0) % 24) + 24) % 24
  return h >= 12 ? "PM" : "AM"
}

function hourAngle(hour24, minute) {
  var h = ((Number(hour24) || 0) % 12 + 12) % 12
  var m = Number(minute) || 0
  return -90 + 30 * (h + m / 60)
}

function minuteAngle(minute) {
  return -90 + 6 * (Number(minute) || 0)
}

function secondAngle(second) {
  return -90 + 6 * (Number(second) || 0)
}

function cookieNeedsSeconds(secondHandStyle) {
  return String(secondHandStyle || "line") !== "hide"
}

function cookieDialMode(dialNumberStyle) {
  var s = String(dialNumberStyle || "full")
  return ["full", "dots", "numbers", "none"].indexOf(s) >= 0 ? s : "full"
}

function cookieDateMode(dateStyle) {
  var s = String(dateStyle || "bubble")
  return ["bubble", "rect", "border", "hide"].indexOf(s) >= 0 ? s : "bubble"
}

function cookieHourHand(style) {
  var s = String(style || "classic")
  if (["classic", "fill", "hollow", "hide"].indexOf(s) < 0) s = "classic"
  return {
    style: s,
    visible: s !== "hide",
    length: 74,
    width: s === "classic" ? 10 : 20,
    fillAlpha: s === "hollow" ? 0 : 1
  }
}

function cookieMinuteHand(style) {
  var s = String(style || "classic")
  if (["classic", "thin", "medium", "bold", "hide"].indexOf(s) < 0) s = "classic"
  var w = s === "bold" ? 20 : (s === "medium" ? 14 : (s === "thin" ? 6 : 5))
  return {
    style: s,
    visible: s !== "hide",
    length: 95,
    width: w,
    tail: s === "classic" ? 15 : 0
  }
}

function cookieSecondHand(style) {
  var s = String(style || "line")
  if (["line", "dot", "both", "hide"].indexOf(s) < 0) s = "line"
  return {
    style: s,
    visible: s !== "hide",
    showLine: s === "line" || s === "both",
    showDot: s === "dot" || s === "both",
    lineLength: 95,
    dotSize: 18,
    dotCenter: 92
  }
}

// Stacked clock: padded 2-digit hours, optional seconds.
function stackedTime(date, is12Hour, showSeconds) {
  var h = hourDigits(date.getHours(), is12Hour)
  var m = pad2(date.getMinutes())
  return showSeconds ? h + ":" + m + ":" + pad2(date.getSeconds()) : h + ":" + m
}

// Smooth clock: fork drops leading zero in 12-hour mode and appends AM/PM.
function smoothTime(date, is12Hour, showSeconds) {
  var h24 = date.getHours()
  var m = pad2(date.getMinutes())
  var sec = showSeconds ? ":" + pad2(date.getSeconds()) : ""
  if (is12Hour) return hourValue(h24, true) + ":" + m + sec + " " + meridian(h24)
  return pad2(h24) + ":" + m + sec
}

function ordinal(n) {
  var v = Math.floor(Math.abs(Number(n) || 0))
  var rem = v % 100
  var s = ["th", "st", "nd", "rd"]
  var suf = s[(rem - 20) % 10] || s[rem] || s[0]
  return pad2(v) + suf
}

function dayShortLower(date) {
  return DAYS_SHORT[date.getDay()].toLowerCase()
}

function formatDateShort(date) {
  return DAYS_SHORT[date.getDay()] + ", " + MONTHS_SHORT[date.getMonth()] + " " + date.getDate()
}

function weightValue(weight) {
  switch (String(weight || "medium")) {
  case "light": return 300
  case "regular": return 400
  case "bold": return 700
  default: return 500
  }
}

function invertRole(role) {
  switch (role) {
  case "primary": return "primaryContainer"
  case "primaryContainer": return "primary"
  case "secondary": return "secondaryContainer"
  case "secondaryContainer": return "secondary"
  case "tertiary": return "tertiaryContainer"
  case "tertiaryContainer": return "tertiary"
  case "onSurface": return "inverseOnSurface"
  case "inverseOnSurface": return "onSurface"
  case "inverseSurface": return "surface"
  case "surface": return "inverseSurface"
  default: return role
  }
}

function resolveRole(key, fallback, invert) {
  var k = String(key || "")
  var base = VALID_ROLES.indexOf(k) >= 0 ? k : (fallback || "primary")
  return invert ? invertRole(base) : base
}

// PixelClock geometry matching ../fork/modules/background/clocks/PixelClock.qml.
function pixelLayout(orientation, is12Hour, showDate) {
  var vertical = String(orientation || "vertical") !== "horizontal"
  var digitsWidth = vertical ? 276 : 420
  var baseWidth = vertical ? 276 : (is12Hour ? 496 : 420)
  var glyphBoxHeight = vertical ? 252 : 150
  var baseHeight = (vertical ? (is12Hour ? 296 : 252) : 150) + (showDate ? (vertical ? 36 : 34) : 0)
  var fringeSize = vertical ? digitsWidth * 0.026 : glyphBoxHeight * 0.03
  var tileW = vertical ? digitsWidth * 0.66 : digitsWidth * 0.30
  var tileH = vertical ? glyphBoxHeight * 0.66 : glyphBoxHeight * 0.9
  var glyphSize = Math.round(vertical ? glyphBoxHeight * 0.66 : glyphBoxHeight * 0.85)
  var pos0X = 0
  var pos1X = vertical ? digitsWidth * 0.30 : digitsWidth * 0.15
  var pos2X = vertical ? 0 : digitsWidth * 0.46
  var pos3X = vertical ? digitsWidth * 0.30 : digitsWidth * 0.60
  var pos0Y = vertical ? glyphBoxHeight * -0.04 : glyphBoxHeight * 0.05
  var pos2Y = vertical ? glyphBoxHeight * 0.42 : glyphBoxHeight * 0.05
  return {
    vertical: vertical,
    digitsWidth: digitsWidth,
    baseWidth: baseWidth,
    glyphBoxHeight: glyphBoxHeight,
    baseHeight: baseHeight,
    fringeSize: fringeSize,
    tileW: tileW,
    tileH: tileH,
    glyphSize: glyphSize,
    pos: [
      { x: pos0X, y: pos0Y },
      { x: pos1X, y: pos0Y },
      { x: pos2X, y: pos2Y },
      { x: pos3X, y: pos2Y }
    ],
    colonX: pos1X + tileW + (pos2X - (pos1X + tileW)) / 2 - digitsWidth * 0.03,
    colonDotSize: glyphBoxHeight * 0.2,
    colonGap: glyphBoxHeight * 0.04,
    meridianX: vertical ? pos2X + tileW * 0.75 : pos3X + tileW - 4,
    meridianYOffset: vertical ? glyphBoxHeight - 4 : pos3YOffset(pos2Y, tileH, glyphBoxHeight),
    meridianSize: Math.round(vertical ? digitsWidth * 0.16 : glyphBoxHeight * 0.36)
  }
}

function pos3YOffset(pos2Y, tileH, glyphBoxHeight) {
  return pos2Y + tileH - glyphBoxHeight * 0.08
}

function clamp(v, lo, hi) {
  return Math.max(lo, Math.min(Math.max(lo, hi), v))
}

function hasCustomPos(x, y) {
  if (x === null || x === undefined || x === "" || y === null || y === undefined || y === "") return false
  var nx = Number(x), ny = Number(y)
  return isFinite(nx) && isFinite(ny) && nx >= 0 && ny >= 0
}

function presetPos(position, screenW, screenH, clockW, clockH, margin, barPos, barExtra) {
  var pos = VALID_POSITIONS.indexOf(position) >= 0 ? position : "bottom-right"
  var atTop = pos.indexOf("top") === 0
  var atBottom = pos.indexOf("bottom") === 0
  var atLeft = /left$/.test(pos)
  var atRight = /right$/.test(pos)
  var m = Number(margin) || 0
  var b = Number(barExtra) || 0
  var mLeft = m + (barPos === "left" ? b : 0)
  var mRight = m + (barPos === "right" ? b : 0)
  var mTop = m + (barPos === "top" ? b : 0)
  var mBottom = m + (barPos === "bottom" ? b : 0)
  var x = atLeft ? mLeft : (atRight ? screenW - mRight - clockW : (screenW + mLeft - mRight - clockW) / 2)
  var y = atTop ? mTop : (atBottom ? screenH - mBottom - clockH : (screenH + mTop - mBottom - clockH) / 2)
  return { x: Math.round(x), y: Math.round(y) }
}

function clampPos(x, y, clockW, clockH, area) {
  return {
    x: Math.round(clamp(Number(x) || 0, area.left, area.right - clockW)),
    y: Math.round(clamp(Number(y) || 0, area.top, area.bottom - clockH))
  }
}

function clockPos(cfgX, cfgY, position, screenW, screenH, clockW, clockH, margin, barPos, barExtra, area) {
  var bounds = area || { left: 0, top: 0, right: screenW, bottom: screenH }
  if (hasCustomPos(cfgX, cfgY)) return clampPos(cfgX, cfgY, clockW, clockH, bounds)
  var p = presetPos(position, screenW, screenH, clockW, clockH, margin, barPos, barExtra)
  return clampPos(p.x, p.y, clockW, clockH, bounds)
}

// The see-through dial's opacity: the fork's WidgetSurface plate, with
// (blurred) or without the wallpaper blurred behind it.
function dialAlpha(style, opacity, blurred) {
  if (style === "blur") return blurred ? Math.max(0.28, Math.min(0.76, opacity > 0 ? opacity * 0.78 : 0.48)) : Math.max(0.85, opacity)
  return blurred ? Math.max(0.16, Math.min(0.58, opacity * 0.56)) : Math.max(0.22, Math.min(0.72, opacity * 0.68))
}
