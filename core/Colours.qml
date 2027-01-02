pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
// Qualified: Qt 6.12's QtQuick has a Color type of its own that shadows
// Omarchy's Color singleton when it is named bare.
import qs.Commons as Commons
import ".."
import "ThemeMode.js" as ThemeMode
import "ColourTune.js" as ColourTune

// Material 3 "tonal spot" scheme, the same scheme Caelestia generates from
// the wallpaper. Here the seed is the active Omarchy theme's accent, so the
// shell recolours itself on `omarchy theme set`; a colour of the user's own;
// or, as in Caelestia, the wallpaper's (appearance.seedFromWallpaper).
//
// HCT tone == CIELAB L*, so tonal palettes are built in CIELAB LCh with the
// seed's hue, then chroma-reduced until the colour fits in sRGB.
QtObject {
  id: root

  // ------------------------------------------------------------- inputs
  readonly property string seedSetting: Config.o.appearance.seed
  readonly property bool seedFromWallpaper: Config.o.appearance.seedFromWallpaper
  // Whether the wallpaper has to be looked at: the Omarchy palette has no seed.
  readonly property bool followWallpaper: seedFromWallpaper && Config.o.appearance.palette === "material"
  // The seed without a preset over it. A wallpaper with no colour to give (a
  // video, a grey or unreadable picture) leaves the theme's accent.
  readonly property color ownSeed: {
    const s = seedFromWallpaper ? wallSeed : seedSetting
    return /^#[0-9a-fA-F]{6}$/.test(s) ? s : Commons.Color.accent
  }
  readonly property color seed: Preset.winter ? "#8ecae6" : ownSeed
  // The wallpaper's seed (WallLuminance samples it, WallSeed.js picks it).
  // Kept on disk too, or every start of the shell would show the theme's
  // colours for a moment first.
  property string wallSeed: ""
  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omacale"
  readonly property FileView wallSeedFile: FileView {
    path: root.stateDir + "/wall-seed"
    blockLoading: true
    printErrors: false
    Component.onCompleted: {
      const s = String(text()).trim()
      if (!root.wallSeed && /^#[0-9a-f]{6}$/.test(s)) root.wallSeed = s
    }
  }
  function setWallSeed(value) {
    if (value === wallSeed) return
    wallSeed = value
    Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && printf "%s\\n" "$2" > "$1/wall-seed.tmp" && mv "$1/wall-seed.tmp" "$1/wall-seed"', "wall-seed", stateDir, value])
  }
  // Light or dark as Omarchy decides it (ThemeMode.js: the theme's `mode`,
  // `theme_type`, a light.mode file, then its background), so the shell, GTK
  // and the templates always agree.
  property string themeText: ""
  property bool themeLightFile: false
  readonly property bool themeLight: ThemeMode.resolveMode(themeText, themeLightFile) === "light"
  readonly property string mode: Config.o.appearance.mode
  // Settings › Style › Palette: "omarchy" skips the generated scheme and
  // paints with the theme's own colours (see `om` below).
  readonly property bool omarchy: !Preset.winter && Config.o.appearance.palette === "omarchy"
  readonly property bool light: omarchy ? themeLight : mode === "light" || (mode !== "dark" && themeLight)
  // Winter brings its own scheme: under a grey one its blue would be lost.
  readonly property string variant: Preset.winter ? "tonalspot" : Config.o.appearance.variant

  // Caelestia's Colours.transparency: light schemes get 0.1 less base alpha.
  // Glass (core/Glass.qml) is translucent too, its body as opaque as it says.
  readonly property bool glass: Config.o.glass.enabled
  readonly property bool transparent: Config.o.appearance.transparency.enabled || glass
  readonly property real trBaseSet: Math.max(0, Math.min(1, glass ? Config.o.glass.opacity : Config.o.appearance.transparency.base - (light ? 0.1 : 0)))
  // A theme's tune can make its panels more solid than the setting.
  readonly property real trBase: omarchy && tune && !glass ? trBaseSet + (1 - trBaseSet) * tune.solid : trBaseSet
  // Under glass the cards are veils over it, as Vitreus's are, not plates.
  readonly property real trLayers: glass ? 0.25 : Math.max(0, Math.min(1, Config.o.appearance.transparency.layers))
  readonly property real baseAlpha: transparent ? trBase : 1
  readonly property real layerAlpha: transparent ? trLayers : 1
  // Mean luminance of the wallpaper (Caelestia's ImageAnalyser), set by
  // WallLuminance; brightens stacked surfaces under transparency.
  property real wallLuminance: 0

  // Colours of the active Omarchy theme, offered as seed swatches.
  property var themeSwatches: []
  // Every named colour in the theme's colors.toml (name -> "#rrggbb").
  property var themeRaw: ({})
  readonly property FileView themeColors: FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/colors.toml"
    printErrors: false
    onLoaded: {
      const want = ["accent", "red", "orange", "yellow", "green", "cyan", "blue", "magenta", "color1", "color2", "color3", "color4", "color5", "color6"]
      const seen = {}, out = [], raw = {}
      seen[String(Commons.Color.accent).toLowerCase()] = true   // already offered as "Theme"
      String(text()).split("\n").forEach(l => {
        const m = l.match(/^\s*([A-Za-z0-9_]+)\s*=\s*["']?(#[0-9A-Fa-f]{6})/)
        if (m) raw[m[1]] = m[2]
        if (m && want.indexOf(m[1]) >= 0 && !seen[m[2].toLowerCase()]) { seen[m[2].toLowerCase()] = true; out.push({ name: m[1], color: m[2] }) }
      })
      root.themeRaw = raw
      root.themeSwatches = out.slice(0, 9)
      root.themeText = text()
    }
  }
  readonly property FileView themeLightMode: FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/light.mode"
    printErrors: false
    onLoaded: root.themeLightFile = true
    onLoadFailed: root.themeLightFile = false
  }
  // Omarchy pushes theme switches over IPC; re-read colors.toml when the
  // theme's colours move (the seed alone misses it when a custom seed is set).
  // Suppress any saved tune briefly until themeName catches up, so the
  // outgoing theme's tune never flashes on the new theme's colours.
  property bool themePending: false
  property Timer themePendingTimer: Timer {
    interval: 200
    onTriggered: root.themePending = false
  }
  readonly property string themeKey: String(Commons.Color.accent) + String(Commons.Color.background) + String(Commons.Color.foreground)
  onThemeKeyChanged: {
    tuneDraft = null
    themePending = true
    themePendingTimer.restart()
    themeColors.reload()
    themeLightMode.reload()
    themeRolesFile.reload()
    themeNameFile.reload()
  }

  // A theme can name its Material roles itself, in an omacale.toml beside its
  // colors.toml (`surfaceContainer = "#0b0d11"`, by the names in `om` below):
  // colors.toml has one background and a dozen named colours, too few to say
  // what a whole Material scheme is. What it leaves out is worked out as ever.
  property var themeRoles: ({})
  readonly property FileView themeRolesFile: FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/omacale.toml"
    printErrors: false
    onLoaded: {
      const out = {}
      String(text()).split("\n").forEach(l => {
        const m = l.match(/^\s*([A-Za-z]+)\s*=\s*["'](#[0-9A-Fa-f]{6})["']/)
        if (m) out[m[1]] = root.hex(m[2])
      })
      root.themeRoles = out
    }
    onLoadFailed: root.themeRoles = ({})
  }

  // The active theme's name, for a custom seed picked under another theme:
  // with appearance.seedFollowsTheme on (the default) a theme switch drops
  // it, so the colours follow the new theme instead of quietly keeping the
  // old seed.
  property string themeName: ""
  readonly property FileView themeNameFile: FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme.name"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { root.themeName = text().trim(); root.themePending = false; root.themePendingTimer.stop() }
    onLoadFailed: { root.themePending = false; root.themePendingTimer.stop() }
  }
  function setSeed(value) {
    Config.set("appearance.seedFromWallpaper", false)
    Config.set("appearance.seed", value)
    Config.set("appearance.seedTheme", value ? themeName : "")
  }
  // The seed kept while the wallpaper was followed comes back as it was: it
  // belongs to the theme it is brought back under, or the next start drops it.
  onSeedFromWallpaperChanged: if (!seedFromWallpaper && Config.loaded && seedSetting && themeName) Config.set("appearance.seedTheme", themeName)
  onThemeNameChanged: {
    tuneDraft = null
    themeRolesFile.reload()
    const a = Config.o.appearance
    if (themeName && a.seedFollowsTheme && !a.seedFromWallpaper && a.seed && a.seedTheme && a.seedTheme !== themeName) setSeed("")
  }

  // ------------------------------------------------------- colour maths
  function lin(c) { return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4) }
  function gam(c) { return c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055 }
  function fLab(t) { return t > 216 / 24389 ? Math.cbrt(t) : (24389 / 27 * t + 16) / 116 }
  function fLabInv(t) { return t * t * t > 216 / 24389 ? t * t * t : (116 * t - 16) / (24389 / 27) }

  function toLch(c) {
    const r = lin(c.r), g = lin(c.g), b = lin(c.b)
    const x = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047
    const y = (0.2126729 * r + 0.7151522 * g + 0.0721750 * b)
    const z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883
    const fx = fLab(x), fy = fLab(y), fz = fLab(z)
    const L = 116 * fy - 16, A = 500 * (fx - fy), B = 200 * (fy - fz)
    return { l: L, c: Math.sqrt(A * A + B * B), h: (Math.atan2(B, A) * 180 / Math.PI + 360) % 360 }
  }

  function lchToRgb(L, C, h) {
    const hr = h * Math.PI / 180
    const A = C * Math.cos(hr), B = C * Math.sin(hr)
    const fy = (L + 16) / 116, fx = fy + A / 500, fz = fy - B / 200
    const x = fLabInv(fx) * 0.95047, y = L > 8 ? fy * fy * fy : L / (24389 / 27), z = fLabInv(fz) * 1.08883
    return [
      3.2404542 * x - 1.5371385 * y - 0.4985314 * z,
      -0.9692660 * x + 1.8760108 * y + 0.0415560 * z,
      0.0556434 * x - 0.2040259 * y + 1.0572252 * z
    ]
  }

  function inGamut(v) { return v[0] >= -1e-4 && v[0] <= 1.0001 && v[1] >= -1e-4 && v[1] <= 1.0001 && v[2] >= -1e-4 && v[2] <= 1.0001 }

  // Colour at a given tone of a (hue, chroma) palette.
  function tone(pal, t) {
    if (t <= 0) return Qt.rgba(0, 0, 0, 1)
    if (t >= 100) return Qt.rgba(1, 1, 1, 1)
    let lo = 0, hi = pal.c, v = lchToRgb(t, hi, pal.h)
    if (!inGamut(v)) {
      for (let i = 0; i < 18; i++) {
        const mid = (lo + hi) / 2
        if (inGamut(lchToRgb(t, mid, pal.h))) lo = mid; else hi = mid
      }
      v = lchToRgb(t, lo, pal.h)
    }
    const cl = x => Math.max(0, Math.min(1, gam(Math.max(0, x))))
    return Qt.rgba(cl(v[0]), cl(v[1]), cl(v[2]), 1)
  }

  // ----------------------------------------------------------- palettes
  readonly property var seedLch: toLch(seed)
  // LCh chroma runs ~10% hotter than HCT chroma; scale the M3 targets down.
  readonly property real k: 0.9
  function hue(d) { return ((seedLch.h + d) % 360 + 360) % 360 }
  // [primary, secondary, tertiary, neutral, neutralVariant] as {h, c}, per
  // Material's dynamic scheme variants.
  readonly property var palettes: {
    const h = seedLch.h, c = seedLch.c
    const P = (dh, ch) => ({ h: hue(dh), c: ch * k })
    switch (variant) {
    case "vibrant": return [P(0, 200), P(15, 24), P(60, 32), P(0, 10), P(0, 12)]
    case "expressive": return [P(240, 40), P(15, 24), P(90, 32), P(15, 8), P(15, 12)]
    case "fidelity": return [P(0, Math.max(c, 36)), P(0, Math.max(c - 32, c * 0.5)), P(60, Math.max(c * 0.6, 24)), P(0, c / 8), P(0, c / 8 + 4)]
    case "content": return [P(0, c), P(0, Math.max(c - 32, c * 0.5)), P(60, Math.max(c * 0.6, 24)), P(0, c / 8), P(0, c / 8 + 4)]
    case "neutral": return [P(0, 12), P(0, 8), P(0, 16), P(0, 2), P(0, 2)]
    case "monochrome": return [P(0, 0), P(0, 0), P(0, 0), P(0, 0), P(0, 0)]
    case "rainbow": return [P(0, 48), P(0, 16), P(60, 24), P(0, 0), P(0, 0)]
    case "fruitsalad": return [P(-50, 48), P(-50, 36), P(0, 36), P(0, 10), P(0, 16)]
    default: return [P(0, Math.max(36, c)), P(0, 16), P(60, 24), P(0, 6), P(0, 8)]
    }
  }
  readonly property var pP: palettes[0]
  readonly property var pS: palettes[1]
  readonly property var pT: palettes[2]
  readonly property var pN: palettes[3]
  readonly property var pNV: palettes[4]
  readonly property var pE: ({ h: 25, c: 84 * k })
  // Caelestia's success roles (its scheme's custom green; #B5CCBA / #374B3E
  // in the default dark scheme): a soft green, like the error palette a
  // fixed hue rather than one turned from the seed.
  readonly property var pSu: ({ h: 145, c: 24 * k })

  function t(pal, darkTone, lightTone) { return tone(pal, light ? lightTone : darkTone) }

  // ------------------------------------------------------ Omarchy palette
  // The theme's colours on the M3 roles, the way Omarchy's own shell uses
  // them: accent for highlights, urgent for errors, surfaces stepped from
  // background towards foreground. Secondary is the accent softened towards
  // the text colour (M3's low-chroma secondary); tertiary is the theme's
  // magenta, else the accent softened further.
  function mix(a, b, f) { return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1) }
  function lum(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b }
  function hex(h) { return Qt.rgba(parseInt(h.slice(1, 3), 16) / 255, parseInt(h.slice(3, 5), 16) / 255, parseInt(h.slice(5, 7), 16) / 255, 1) }
  function byteHex(n) { const v = Math.round(Math.max(0, Math.min(1, n)) * 255); return (v < 16 ? "0" : "") + v.toString(16) }
  function toHex(c) { return "#" + byteHex(c.r) + byteHex(c.g) + byteHex(c.b) }

  // ------------------------------------------------------- per-theme tune
  property var tuneDraft: null
  function tunesMap() {
    const raw = Config.o.appearance.tunes
    return (raw && typeof raw === "object" && !Array.isArray(raw)) ? raw : ({})
  }
  readonly property var savedTune: {
    if (!themeName || themePending) return null
    const map = tunesMap()
    if (!Object.prototype.hasOwnProperty.call(map, themeName)) return null
    const entry = map[themeName]
    if (!entry || typeof entry !== "object" || Array.isArray(entry)) return null
    return ColourTune.normalise(entry)
  }
  readonly property var tune: tuneDraft ? ColourTune.normalise(tuneDraft) : savedTune
  readonly property var tuneInput: {
    const raw = themeRaw
    return {
      bg: toHex(Commons.Color.popups.background),
      fg: toHex(Commons.Color.popups.text),
      accent: toHex(Commons.Color.accent),
      urgent: toHex(Commons.Color.urgent),
      magenta: raw.magenta || raw.color5 || "",
      green: raw.green || raw.color2 || "",
      light: themeLight
    }
  }
  // Computed once per change, never per role lookup.
  readonly property var tuned: {
    if (!omarchy || !tune) return null
    const raw = ColourTune.roles(tuneInput, tune)
    const out = {}
    for (const k in raw) out[k] = hex(raw[k])
    return out
  }
  function copyTunesWithout(name) {
    const map = tunesMap(), out = {}
    for (const k in map) {
      if (!Object.prototype.hasOwnProperty.call(map, k) || k === name) continue
      const v = map[k]
      if (v && typeof v === "object" && !Array.isArray(v)) out[k] = ColourTune.normalise(v)
    }
    return out
  }
  function startTune() {
    if (!themeName) return
    const out = copyTunesWithout(themeName)
    out[themeName] = ColourTune.auto(tuneInput, wallLuminance)
    tuneDraft = null
    Config.set("appearance.tunes", out)
  }
  function setTune(patch, commit) {
    if (!themeName) return
    const base = tune || ColourTune.auto(tuneInput, wallLuminance)
    const next = ColourTune.normalise(Object.assign({}, base, patch || {}))
    if (!commit) {
      tuneDraft = next
      return
    }
    const out = copyTunesWithout(themeName)
    out[themeName] = next
    tuneDraft = null
    Config.set("appearance.tunes", out)
  }
  // A drag has ended: save what it left.
  function commitTune() { if (tuneDraft) setTune({}, true) }
  function resetTune() {
    tuneDraft = null
    if (!themeName) return
    const map = tunesMap()
    if (!Object.prototype.hasOwnProperty.call(map, themeName)) return
    Config.set("appearance.tunes", copyTunesWithout(themeName))
  }
  readonly property var om: {
    // The surfaces Omarchy draws its own panels in (the theme's shell.toml
    // [popups]: the theme's background and foreground unless the theme says
    // otherwise, as aether's do), so Omacale's match them. Alpha stays
    // Omacale's (Settings › Transparency).
    const pb = Commons.Color.popups.background
    const bg = Qt.rgba(pb.r, pb.g, pb.b, 1), fg = Commons.Color.popups.text
    const raw = themeRaw
    const named = (keys, fallback) => { for (const k of keys) if (raw[k]) return hex(raw[k]); return fallback }
    // Text on a colour: whichever of background/foreground contrasts more.
    const on = c => Math.abs(lum(c) - lum(bg)) >= Math.abs(lum(c) - lum(fg)) ? bg : fg
    const s = f => mix(bg, fg, f)
    const o = {}
    const role = (name, c) => {
      o[name] = c
      o["on" + name[0].toUpperCase() + name.slice(1)] = on(c)
      o[name + "Container"] = mix(bg, c, 0.3)
      o["on" + name[0].toUpperCase() + name.slice(1) + "Container"] = mix(c, fg, 0.4)
    }
    role("primary", Commons.Color.accent)
    role("secondary", mix(Commons.Color.accent, fg, 0.45))
    role("tertiary", named(["magenta", "color5"], mix(Commons.Color.accent, fg, 0.7)))
    role("error", Commons.Color.urgent)
    role("success", named(["green", "color2"], mix(Commons.Color.accent, fg, 0.5)))
    o.surface = bg
    o.surfaceDim = mix(bg, Qt.rgba(0, 0, 0, 1), 0.15)
    o.surfaceBright = s(0.2)
    o.surfaceContainerLowest = mix(bg, light ? Qt.rgba(1, 1, 1, 1) : Qt.rgba(0, 0, 0, 1), 0.3)
    o.surfaceContainerLow = s(0.04)
    o.surfaceContainer = s(0.07)
    o.surfaceContainerHigh = s(0.11)
    o.surfaceContainerHighest = s(0.15)
    o.onSurface = fg
    o.surfaceVariant = s(0.2)
    o.onSurfaceVariant = s(0.78)
    o.outline = s(0.55)
    o.outlineVariant = s(0.25)
    o.inversePrimary = mix(Commons.Color.accent, light ? fg : bg, 0.4)
    o.inverseSurface = fg
    o.inverseOnSurface = bg
    return o
  }
  // Settings › Style › Pure black: dark schemes only. Panels are #000 and the
  // card steps are neutral greys just above it, so cards still read on black.
  readonly property bool pureBlack: Config.o.appearance.pureBlack && !light
  function grey(v) { return Qt.rgba(v, v, v, 1) }
  // A role's colour: the theme's in Omarchy mode (its own omacale.toml first),
  // else the tone from the scheme.
  readonly property var blackSurfaces: ({
    surface: 0, surfaceDim: 0, surfaceContainerLowest: 0, surfaceContainerLow: 0.05,
    surfaceContainer: 0.08, surfaceContainerHigh: 0.11, surfaceContainerHighest: 0.15, surfaceBright: 0.18
  })
  function role(name, pal, darkTone, lightTone) {
    if (pureBlack && blackSurfaces[name] !== undefined) return grey(blackSurfaces[name])
    return omarchy ? (tuned ? tuned[name] : themeRoles[name]) || om[name] : t(pal, darkTone, lightTone)
  }

  // --------------------------------------------------------------- roles
  readonly property color m3primary: role("primary", pP, 80, 40)
  readonly property color m3onPrimary: role("onPrimary", pP, 20, 100)
  readonly property color m3primaryContainer: role("primaryContainer", pP, 30, 90)
  readonly property color m3onPrimaryContainer: role("onPrimaryContainer", pP, 90, 10)
  readonly property color m3secondary: role("secondary", pS, 80, 40)
  readonly property color m3onSecondary: role("onSecondary", pS, 20, 100)
  readonly property color m3secondaryContainer: role("secondaryContainer", pS, 30, 90)
  readonly property color m3onSecondaryContainer: role("onSecondaryContainer", pS, 90, 10)
  readonly property color m3tertiary: role("tertiary", pT, 80, 40)
  readonly property color m3onTertiary: role("onTertiary", pT, 20, 100)
  readonly property color m3tertiaryContainer: role("tertiaryContainer", pT, 30, 90)
  readonly property color m3onTertiaryContainer: role("onTertiaryContainer", pT, 90, 10)
  readonly property color m3inversePrimary: role("inversePrimary", pP, 40, 80)
  readonly property color m3error: role("error", pE, 80, 40)
  readonly property color m3onError: role("onError", pE, 20, 100)
  readonly property color m3errorContainer: role("errorContainer", pE, 30, 90)
  readonly property color m3onErrorContainer: role("onErrorContainer", pE, 90, 10)
  readonly property color m3success: role("success", pSu, 80, 40)
  readonly property color m3onSuccess: role("onSuccess", pSu, 20, 100)
  readonly property color m3successContainer: role("successContainer", pSu, 30, 90)
  readonly property color m3onSuccessContainer: role("onSuccessContainer", pSu, 90, 10)

  // ------------------------------------------------------- transparency
  // Caelestia services/Colours.qml. With transparency off every colour is
  // returned as is. On, layer 0 (the drawer surface) only takes the base
  // alpha; higher layers take the layer alpha and are pushed lighter (darker
  // for stacked layers in light mode), more so over a bright wallpaper, so a
  // card stacked on a card still reads as a separate surface.
  function getLuminance(c) {
    if (c.r == 0 && c.g == 0 && c.b == 0) return 0
    return Math.sqrt(0.299 * (c.r ** 2) + 0.587 * (c.g ** 2) + 0.114 * (c.b ** 2))
  }
  function alterColour(c, a, layer) {
    const luminance = getLuminance(c)
    const offset = (!light || layer == 1 ? 1 : -layer / 2) * (light ? 0.2 : 0.3) * (1 - trBase) * (1 + wallLuminance * (light ? (layer == 1 ? 3 : 1) : 2.5))
    // Caelestia divides by zero for pure black; lift it to grey instead.
    if (luminance === 0) { const v = Math.max(0, Math.min(1, offset)); return Qt.rgba(v, v, v, a) }
    const scale = (luminance + offset) / luminance
    const cl = x => Math.max(0, Math.min(1, x))
    return Qt.rgba(cl(c.r * scale), cl(c.g * scale), cl(c.b * scale), a)
  }
  // Colours.layer(c, n): pass an opaque colour (see `palette`). Layer 1 is
  // Caelestia's tPalette, which the m3surface* roles below already are.
  function layer(c, n) {
    if (!transparent) return c
    return n === 0 ? Qt.alpha(c, trBase) : alterColour(c, trLayers, n === undefined ? 1 : n)
  }

  // Opaque surface roles (Caelestia's Colours.palette), for Colours.layer.
  readonly property QtObject palette: QtObject {
    readonly property color m3surface: root.role("surface", root.pN, 6, 98)
    readonly property color m3surfaceContainerLowest: root.role("surfaceContainerLowest", root.pN, 4, 100)
    readonly property color m3surfaceContainerLow: root.role("surfaceContainerLow", root.pN, 10, 96)
    readonly property color m3surfaceContainer: root.role("surfaceContainer", root.pN, 12, 94)
    readonly property color m3surfaceContainerHigh: root.role("surfaceContainerHigh", root.pN, 17, 92)
    readonly property color m3surfaceContainerHighest: root.role("surfaceContainerHighest", root.pN, 22, 90)
  }

  // Surfaces honour transparency, as Caelestia's tPalette.
  readonly property color m3surface: layer(palette.m3surface, 0)
  readonly property color m3surfaceDim: role("surfaceDim", pN, 6, 87)
  readonly property color m3surfaceBright: role("surfaceBright", pN, 24, 98)
  readonly property color m3surfaceContainerLowest: layer(palette.m3surfaceContainerLowest)
  readonly property color m3surfaceContainerLow: layer(palette.m3surfaceContainerLow)
  readonly property color m3surfaceContainer: layer(palette.m3surfaceContainer)
  readonly property color m3surfaceContainerHigh: layer(palette.m3surfaceContainerHigh)
  readonly property color m3surfaceContainerHighest: layer(palette.m3surfaceContainerHighest)
  readonly property color m3onSurface: role("onSurface", pN, 90, 10)
  readonly property color m3surfaceVariant: role("surfaceVariant", pNV, 30, 90)
  // Under frosted glass secondary text is taken 40% of the way to the main
  // text colour: the lifted glass behind it eats its contrast (Vitreus holds
  // its text at 4.5:1 against the glass for the same reason).
  readonly property color onSurfaceVariantRole: role("onSurfaceVariant", pNV, 80, 30)
  readonly property color m3onSurfaceVariant: glass ? Qt.rgba(
    onSurfaceVariantRole.r + (m3onSurface.r - onSurfaceVariantRole.r) * 0.4,
    onSurfaceVariantRole.g + (m3onSurface.g - onSurfaceVariantRole.g) * 0.4,
    onSurfaceVariantRole.b + (m3onSurface.b - onSurfaceVariantRole.b) * 0.4, 1) : onSurfaceVariantRole
  readonly property color m3outline: role("outline", pNV, 60, 50)
  readonly property color m3outlineVariant: role("outlineVariant", pNV, 30, 80)
  readonly property color m3inverseSurface: role("inverseSurface", pN, 90, 20)
  readonly property color m3inverseOnSurface: role("inverseOnSurface", pN, 20, 95)
  readonly property color m3scrim: Qt.rgba(0, 0, 0, 1)
  readonly property color m3shadow: Qt.rgba(0, 0, 0, 1)
}
