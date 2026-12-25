.pragma library

// The rows of the popovers that edit the desktop in place (DeskEditor.qml):
// the fork's Widget-, Clock- and LyricsQuickPopover.qml, for what Omacale
// has. Free of Qt types so Node can test it (tests/test-editor.js).
//
// { type, id, label, options, ... }; `id` is a config key under the item's own,
// or a widget option's id. `when` is { id, values }: the row shows only then.
// `needs` is an id that must be on, or the row is dimmed.

var POSITIONS = ["top-left", "top-center", "top-right", "middle-left", "middle-center", "middle-right", "bottom-left", "bottom-center", "bottom-right"]
var ROLES = [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["onSurface", "On Surface"], ["inverseSurface", "Inverse"],
  ["primaryContainer", "Primary C"], ["secondaryContainer", "Secondary C"], ["tertiaryContainer", "Tertiary C"]]

function list(pairs) { return pairs.map(function (p) { return { value: p[0], label: p[1], icon: p[2] || "" } }) }
function roles(n, first) { return list((first ? [first] : []).concat(ROLES.slice(0, n))) }
function chips(id, label, pairs, more) { return Object.assign({ type: "chips", id: id, label: label, options: list(pairs) }, more) }
function toggle(id, label, more) { return Object.assign({ type: "toggle", id: id, label: label }, more) }
function swatches(id, label, options, more) { return Object.assign({ type: "swatches", id: id, label: label, options: options }, more) }
function slider(id, label, from, to, step, unit, more) { return Object.assign({ type: "slider", id: id, label: label, from: from, to: to, step: step, unit: unit }, more) }

var SURFACES = [["glass", "Glass"], ["blur", "Blur"], ["material", "Material"]]
var WEIGHTS = [["light", "Light"], ["regular", "Regular"], ["medium", "Medium"], ["bold", "Bold"]]

function lyricsRows() {
  return [
    chips("style", "Style", [["apple", "Apple Flow"], ["minimal", "Minimal"], ["editorial", "Editorial"], ["neon", "Neon Glow"]], { accent: true }),
    chips("alignment", "Text Alignment", [["0", "Left", "format_align_left"], ["1", "Center", "format_align_center"], ["2", "Right", "format_align_right"]], { type: "segments", number: true }),
    chips("options.verticalAnchor", "Active Line Anchor", [["top", "Top", "vertical_align_top"], ["center", "Center", "vertical_align_center"], ["bottom", "Bottom", "vertical_align_bottom"]], { type: "segments" }),
    { type: "position", id: "position", label: "Screen Position" },
    chips("options.lineCount", "Visible Lines", [["1", "1"], ["3", "3"], ["5", "5"]], { number: true }),
    slider("width", "Width", 260, 1100, 20, " px"),
    slider("scale", "Scale", 0.6, 2.4, 0.05, "\u00d7", { first: 1 }),
    chips("surfaceStyle", "Surface", SURFACES),
    toggle("background.enabled", "Card Background"),
    slider("background.opacity", "Opacity", 0.1, 1, 0.01, "%", { needs: "background.enabled" }),
    chips("options.fontFamily", "Font", [["body", "Body"], ["clock", "Clock"], ["mono", "Mono"]]),
    chips("options.fontWeight", "Weight", [["regular", "Regular"], ["medium", "Medium"], ["demibold", "SemiBold"], ["bold", "Bold"], ["black", "Black"]]),
    swatches("options.activeColor", "Active Line Color", roles(8, ["auto", "Auto"])),
    swatches("options.unsungColor", "Unsung Color", roles(8, ["auto", "Auto"])),
    swatches("options.inactiveColor", "Inactive Line Color", roles(8, ["auto", "Auto"])),
    { type: "head", id: "", label: "Karaoke & Effects" },
    toggle("options.wordLift", "Word lift"),
    toggle("options.depthBlur", "Depth blur"),
    toggle("options.fadeEdges", "Fade edges"),
    toggle("options.showInstrumentalDots", "Instrumental dots"),
    toggle("options.showBackingVocals", "Backing vocals"),
    toggle("options.duetOppositeAlign", "Duet alignment"),
    toggle("options.lineSyncedSweep", "Line-synced sweep"),
    chips("options.secondaryTextMode", "Secondary Text", [["off", "Off"], ["auto", "Auto"], ["translation", "Translation"], ["romanization", "Romanized"]]),
    toggle("shadow.enabled", "Drop shadow"),
    toggle("invertColors", "Invert colors")
  ]
}

function clockRows(shapes) {
  function on(styles) { return { when: { id: "style", values: styles } } }
  var cookie = on(["cookie"]), pixel = on(["pixel"]), stacked = on(["stacked"])
  return [
    chips("style", "Style", [["classic", "Classic"], ["cookie", "Cookie"], ["pixel", "Pixel"], ["stacked", "Stacked"], ["smooth", "Smooth"]], { accent: true }),
    chips("surfaceStyle", "Surface", SURFACES, Object.assign({ badge: true }, cookie)),
    toggle("background.enabled", "Card Background", on(["classic", "pixel", "stacked", "smooth"])),
    slider("background.opacity", "Opacity", 0.1, 1, 0.01, "%", Object.assign({ needs: "background.enabled" }, on(["classic", "pixel", "stacked", "smooth"]))),
    slider("scale", "Scale", 0.5, 3, 0.05, "\u00d7", { first: 1 }),
    { type: "position", id: "position", label: "Screen Position" },
    Object.assign({ type: "shapes", id: "options.shape", label: "Shape", options: shapes }, cookie),
    toggle("options.constantlyRotate", "Rotate Shape", cookie),
    toggle("options.timeIndicators", "Digital Backdrop", cookie),
    chips("options.hourHandStyle", "Hour Hand", [["classic", "Classic"], ["fill", "Fill"], ["hollow", "Hollow"], ["hide", "Hide"]], cookie),
    chips("options.minuteHandStyle", "Minute Hand", [["classic", "Classic"], ["thin", "Thin"], ["medium", "Medium"], ["bold", "Bold"], ["hide", "Hide"]], cookie),
    chips("options.secondHandStyle", "Second Hand", [["line", "Line"], ["dot", "Dot"], ["both", "Both"], ["hide", "Hide"]], cookie),
    chips("options.dialNumberStyle", "Dial", [["full", "Ticks"], ["dots", "Dots"], ["numbers", "Numbers"], ["none", "None"]], cookie),
    chips("options.dateStyle", "Date Badge", [["bubble", "Bubble"], ["rect", "Filled"], ["border", "Outline"], ["hide", "Hide"]], cookie),
    chips("options.orientation", "Orientation", [["vertical", "Vertical"], ["horizontal", "Horizontal"]], pixel),
    chips("options.font", "Font", [["gsans", "Google Sans"], ["clock", "Rubik"]], pixel),
    swatches("options.boldColor", "Bold Digit", roles(8), pixel),
    swatches("options.softColor", "Soft Digit", roles(8), pixel),
    chips("options.alignment", "Alignment", [["left", "Left", "format_align_left"], ["center", "Center", "format_align_center"], ["right", "Right", "format_align_right"]], Object.assign({ type: "segments" }, stacked)),
    chips("options.weight", "Weight", WEIGHTS, stacked),
    slider("options.fontSize", "Time Size", 36, 160, 4, " px", stacked),
    swatches("options.colorRole", "Accent", roles(5, ["", "Default"]), on(["classic"])),
    swatches("options.timeColor", "Time Color", roles(8), stacked),
    swatches("options.labelColor", "Date Color", roles(8), stacked),
    swatches("options.timeColor", "Time Color", roles(5), on(["smooth"])),
    toggle("options.showDateAndWeather", "Date & Weather", on(["smooth"])),
    toggle("options.showSeconds", "Show Seconds", on(["classic", "stacked", "smooth"])),
    toggle("options.showDate", "Show Date", on(["classic", "pixel", "stacked"])),
    { type: "head", id: "", label: "Behavior" },
    toggle("shadow.enabled", "Drop shadow"),
    toggle("invertColors", "Invert colors")
  ]
}

// Settings' rows for a widget type (WidgetGrid.js optionRows) as the popover
// shows them: size and scale first, a shape or a colour to pick by eye.
function widgetRows(rows) {
  var order = ["sizeMode", "scale", "path", "content", "fitMode", "size", "style", "outerShape"]
  function at(r) { var i = order.indexOf(r.id); return i < 0 ? order.length + (r.type === "toggle" ? 1 : 0) : i }
  return rows.map(function (r, i) {
    var o = Object.assign({ at: i }, r)
    if (r.type === "select") o.type = "chips"
    if (r.id === "sizeMode") o.accent = true
    if (r.id === "style") { o.label = "Surface"; o.badge = true }
    if (r.id === "outerShape") { o.type = "shapes"; o.label = "Outer Shape"; o.options = r.options.filter(function (s) { return s.value !== "" }) }
    if (r.id === "colorRole") { o.type = "swatches"; o.label = "Text Color" }
    if (r.id === "scale") o.label = "Scale"
    if (r.id === "path") o.type = "file"
    if (r.id === "showActions") o.label = "Show Lock / Power Actions"
    return o
  }).sort(function (a, b) { return at(a) - at(b) || a.at - b.at })
}

function snap(v, from, to, step) {
  var n = Math.max(from, Math.min(to, from + Math.round((v - from) / step) * step))
  return Math.round(n * 1000) / 1000
}
function show(v, unit) {
  var n = Number(v) || 0
  if (unit === "%") return Math.round(n * 100) + "%"
  if (unit === "\u00d7") return n.toFixed(2) + unit
  return Math.round(n) + unit
}
function labelOf(options, value) {
  for (var i = 0; i < options.length; i++) if (options[i].value === value) return options[i].label
  return ""
}
function positionLabel(p) {
  return String(p || "").split("-").map(function (w) { return w.charAt(0).toUpperCase() + w.slice(1) }).join(" ").replace("Middle Center", "Center")
}
// Where a popover w by h goes: left of the card, right of it, or under or over.
function placeBeside(card, w, h, area, gap) {
  var clamp = function (v, lo, hi) { return Math.max(lo, Math.min(Math.max(lo, hi), v)) }
  var left = card.x - gap - w, right = card.x + card.w + gap, x, y = card.y
  if (left >= area.left) x = left
  else if (right + w <= area.right) x = right
  else {
    x = card.x + (card.w - w) / 2
    y = card.y + card.h + gap + h <= area.bottom ? card.y + card.h + gap : card.y - gap - h
  }
  return { x: Math.round(clamp(x, area.left, area.right - w)), y: Math.round(clamp(y, area.top, area.bottom - h)) }
}
