.pragma library

// Omacale settings, laid out like the fork's Nexus: top-level pages grouped by
// category in the navigation pane, sub-pages opened from "nav" rows. Pages,
// their order and their wording are the fork's where both have the setting; as
// there, rows and choices carry no icons, only the "nav" ones do.
//
// Row types:
//   section  { text }
//   toggle   { key, label, subtext }
//   stepper  { key, label, subtext, from, to, step, scale? (100: a fraction, as %) }
//   slider   { key, label, from, to, step, unit, decimals?, commit?: "release" }
//   select   { key, label, subtext, options: [{ value, label }] }
//   text     { key, label, subtext, placeholder }
//   nav      { icon, label, subtext, page, status? }
//   custom   { comp }  — rendered by a dedicated component
// Any row can carry `when: { key, value }` (or a list of them, all of which
// must hold); it is dimmed and inert unless that setting has that value, or
// left out altogether with `hide: true`.

// "00:00" … "23:30", for the night light's custom times.
function halfHours() {
  var out = []
  for (var h = 0; h < 24; h++) for (var m = 0; m < 60; m += 30) {
    var t = (h < 10 ? "0" : "") + h + ":" + (m ? "30" : "00")
    out.push({ value: t, label: t })
  }
  return out
}

var PRESET_DEFAULT = { key: "preset.active", notValue: "winter" }
var PRESET_WINTER = { key: "preset.active", value: "winter" }
var WINTER_SNOW = [PRESET_WINTER, { key: "preset.snow", value: true }]
var LIQUID_ON = { key: "liquid.enabled", value: true }
var LIQUID_CUSTOM = [LIQUID_ON, { key: "liquid.preset", value: "custom" }]
var NOTCH_ON = { key: "notch.enabled", value: true }
var NOTCH_CLOCK = [NOTCH_ON, { key: "notch.showClock", value: true }]
var ISLANDS_ON = { key: "appearance.islands", value: true }
var ISLANDS_OFF = { key: "appearance.islands", value: false }
var ISLANDS_WIDGETS = [ISLANDS_ON, { key: "appearance.islandMode", value: "widgets" }]
var GLASS_ON = { key: "glass.enabled", value: true }
var CLOCK_ON = { key: "background.desktopClock.enabled", value: true }
var VIS_ON = { key: "background.visualiser.enabled", value: true }
function visStyle(s) { return [VIS_ON, { key: "background.visualiser.style", value: s }] }
var VIS_ROLES = [
  { value: "primary", label: "Primary" }, { value: "inversePrimary", label: "Inverse Primary" }, { value: "secondary", label: "Secondary" },
  { value: "tertiary", label: "Tertiary" }, { value: "onSurface", label: "On Surface" }, { value: "primaryContainer", label: "Primary Container" },
  { value: "secondaryContainer", label: "Secondary Container" }, { value: "tertiaryContainer", label: "Tertiary Container" }, { value: "inverseSurface", label: "Inverse Surface" }
]
// The styles with a baseline to mirror across.
var VIS_FLAT = [VIS_ON, { key: "background.visualiser.style", values: ["aurora", "bars", "wave", "dots"] }]
var LYRICS_ON = { key: "background.desktopLyrics.enabled", value: true }
var LYRICS_BG = [LYRICS_ON, { key: "background.desktopLyrics.background.enabled", value: true }]
var LYRICS_SHADOW = [LYRICS_ON, { key: "background.desktopLyrics.shadow.enabled", value: true }]
var WIDGETS_ON = { key: "background.desktopWidgets.enabled", value: true }
var CLEAR_ON = { key: "appearance.transparency.enabled", value: true }
var CLEAR_BLUR = [CLEAR_ON, { key: "appearance.transparency.tuneBlur", value: true }]
var UTIL_ON = { key: "utilities.enabled", value: true }
var CLOCK_CLASSIC = [CLOCK_ON, { key: "background.desktopClock.style", value: "classic" }]
var CLOCK_COOKIE = [CLOCK_ON, { key: "background.desktopClock.style", value: "cookie" }]
var CLOCK_PIXEL = [CLOCK_ON, { key: "background.desktopClock.style", value: "pixel" }]
var CLOCK_STACKED = [CLOCK_ON, { key: "background.desktopClock.style", value: "stacked" }]
var CLOCK_SMOOTH = [CLOCK_ON, { key: "background.desktopClock.style", value: "smooth" }]
var CLOCK_SECONDS = [CLOCK_ON, { key: "background.desktopClock.style", values: ["classic", "stacked", "smooth"] }]
var CLOCK_DATE = [CLOCK_ON, { key: "background.desktopClock.style", values: ["classic", "pixel", "stacked"] }]

var LYRICS_ROLES = [
  { value: "auto", label: "Auto" },
  { value: "primary", label: "Primary" },
  { value: "secondary", label: "Secondary" },
  { value: "tertiary", label: "Tertiary" },
  { value: "onSurface", label: "On surface" },
  { value: "inverseSurface", label: "Inverse surface" },
  { value: "primaryContainer", label: "Primary container" },
  { value: "secondaryContainer", label: "Secondary container" },
  { value: "tertiaryContainer", label: "Tertiary container" }
]
var CLOCK_ROLES = [
  { value: "primary", label: "Primary" },
  { value: "primaryContainer", label: "Primary container" },
  { value: "secondary", label: "Secondary" },
  { value: "secondaryContainer", label: "Secondary container" },
  { value: "tertiary", label: "Tertiary" },
  { value: "tertiaryContainer", label: "Tertiary container" },
  { value: "onSurface", label: "On surface" },
  { value: "inverseSurface", label: "Inverse surface" },
  { value: "inverseOnSurface", label: "Inverse on surface" },
  { value: "surface", label: "Surface" }
]
var CLOCK_CLASSIC_ROLES = [
  { value: "", label: "Default" },
  { value: "primary", label: "Primary" },
  { value: "secondary", label: "Secondary" },
  { value: "tertiary", label: "Tertiary" },
  { value: "onSurface", label: "On surface" },
  { value: "inverseSurface", label: "Inverse surface" }
]
var CLOCK_SMOOTH_ROLES = [
  { value: "onSurface", label: "On surface" },
  { value: "primary", label: "Primary" },
  { value: "secondary", label: "Secondary" },
  { value: "tertiary", label: "Tertiary" },
  { value: "inverseSurface", label: "Inverse surface" }
]
var CLOCK_WEIGHTS = [
  { value: "light", label: "Light" },
  { value: "regular", label: "Regular" },
  { value: "medium", label: "Medium" },
  { value: "bold", label: "Bold" }
]
var COOKIE_SHAPES = [
  { value: "Cookie9Sided", label: "Cookie (9-sided)" },
  { value: "Cookie12Sided", label: "Cookie (12-sided)" },
  { value: "Cookie7Sided", label: "Cookie (7-sided)" },
  { value: "Cookie6Sided", label: "Cookie (6-sided)" },
  { value: "Cookie4Sided", label: "Cookie (4-sided)" },
  { value: "Puffy", label: "Puffy" },
  { value: "Sunny", label: "Sunny" },
  { value: "VerySunny", label: "Very sunny" },
  { value: "SoftBurst", label: "Soft burst" },
  { value: "Circle", label: "Circle" },
  { value: "Pill", label: "Pill" },
  { value: "Clover4Leaf", label: "Clover (4-leaf)" },
  { value: "Clover8Leaf", label: "Clover (8-leaf)" },
  { value: "Flower", label: "Flower" },
  { value: "Gem", label: "Gem" },
  { value: "Heart", label: "Heart" },
  { value: "Ghostish", label: "Ghostish" },
  { value: "ClamShell", label: "Clam shell" },
  { value: "Bun", label: "Bun" },
  { value: "Square", label: "Square" },
  { value: "Diamond", label: "Diamond" },
  { value: "Pentagon", label: "Pentagon" },
  { value: "Arch", label: "Arch" }
]

// Does a row's `when` hold, `get` reading a setting.
// A list may reach here as QML's own sequence, which Array.isArray doesn't
// know, so a single condition is told by its `key`.
function whenHolds(when, get) {
  if (!when) return true
  var all = when.key !== undefined ? [when] : when
  for (var i = 0; i < all.length; i++) {
    var c = all[i], v = get(c.key)
    if (c.values ? c.values.indexOf(v) < 0 : c.notValue !== undefined ? v === c.notValue : v !== c.value) return false
  }
  return true
}

var pages = [
  {
    id: "style", label: "Wallpaper & style", icon: "palette", category: "appearance",
    description: "Wallpaper, fonts, colours",
    rows: [
      { type: "custom", comp: "preview" },
      { type: "section", text: "Wallpaper" },
      { type: "custom", comp: "wallpaperActions" },
      { type: "section", text: "Appearance" },
      { type: "toggle", key: "appearance.pureBlack", label: "Bezel mode (Pitch black)", subtext: "Make the shell pitch black to blend with display bezels (dark mode)" },
      { type: "toggle", key: "appearance.islands", label: "Islands", subtext: "Float the taskbar, notch, and drawers as separate rounded islands" },
      { type: "select", key: "appearance.islandMode", when: ISLANDS_ON, hide: true, label: "Island bar layout", subtext: "Unified bar pill, start/center/end sections, or individual widget pills", options: [
        { value: "sections", label: "Section islands" },
        { value: "widgets", label: "Widget islands" },
        { value: "unified", label: "Unified bar" }
      ] },
      { type: "stepper", key: "appearance.islandGap", when: ISLANDS_ON, hide: true, label: "Island edge gap", subtext: "Distance from screen edges and between floating drawers (px)", from: 0, to: 28, step: 1 },
      { type: "stepper", key: "appearance.islandBarPadding", when: ISLANDS_ON, hide: true, label: "Island bar padding", subtext: "Inner padding around widgets inside bar islands (px)", from: 0, to: 16, step: 1 },
      { type: "stepper", key: "appearance.islandWidgetGap", when: ISLANDS_WIDGETS, hide: true, label: "Widget island gap", subtext: "Spacing between individual widget pills (px)", from: 2, to: 20, step: 1 },
      { type: "toggle", key: "appearance.transparency.enabled", label: "Transparency" },
      { type: "slider", key: "appearance.transparency.base", when: CLEAR_ON, label: "Base transparency level", from: 0, to: 1, step: 0.01, unit: "%" },
      { type: "slider", key: "appearance.transparency.layers", when: CLEAR_ON, label: "Layer transparency level", from: 0, to: 1, step: 0.01, unit: "%" },
      { type: "toggle", key: "appearance.transparency.tuneBlur", when: CLEAR_ON, label: "Set Hyprland's blur", subtext: "Off, the blur is your own or Omarchy's. Yours is put back when this or transparency goes off" },
      { type: "slider", key: "appearance.transparency.blurSize", when: CLEAR_BLUR, hide: true, label: "Blur size", from: 1, to: 20, step: 1, decimals: 0 },
      { type: "slider", key: "appearance.transparency.blurPasses", when: CLEAR_BLUR, hide: true, label: "Blur passes", from: 1, to: 5, step: 1, decimals: 0 },
      { type: "slider", key: "appearance.transparency.blurBrightness", when: CLEAR_BLUR, hide: true, label: "Blur brightness", from: 0.5, to: 1.5, step: 0.01, unit: "%" },
      { type: "toggle", key: "appearance.shadow", label: "Drawer shadows", subtext: "Drop shadow behind the bar and drawers" },
      { type: "toggle", key: "general.settingsWindow", label: "Settings in a window", subtext: "Open Settings as a window of its own instead of a drawer" }
    ]
  },
  {
    id: "presets", label: "Presets", icon: "style", category: "appearance",
    description: "Default, winter",
    rows: [
      { type: "custom", comp: "presets", search: [
        { type: "presets", label: "Presets", subtext: "Default or Winter — layered over your settings without changing them" }
      ] },
      { type: "section", text: "Winter" },
      { type: "toggle", key: "preset.snow", when: PRESET_WINTER, hide: true, label: "Falling snow", subtext: "Gentle snowfall across the desktop and softly behind the dashboard" },
      { type: "slider", key: "preset.snowAmount", when: WINTER_SNOW, hide: true, label: "Snow amount", from: 0, to: 1, step: 0.05, unit: "%" },
      { type: "toggle", key: "preset.barSnow", when: PRESET_WINTER, hide: true, label: "Snow on the bar", subtext: "Snow caps on the pills, snowflake workspaces and a winter hat on the logo" },
      { type: "toggle", key: "preset.snowOnBattery", when: WINTER_SNOW, hide: true, label: "Snow on battery", subtext: "Keep snow falling while unplugged" }
    ]
  },
  {
    id: "background", label: "Background elements", icon: "wallpaper", category: "appearance",
    description: "Clock, lyrics, visualiser, widgets",
    rows: [
      { type: "nav", icon: "schedule", label: "Desktop clock", page: "deskClock", status: "background.desktopClock.enabled" },
      { type: "nav", icon: "lyrics", label: "Desktop lyrics", page: "deskLyrics", status: "background.desktopLyrics.enabled" },
      { type: "nav", icon: "equalizer", label: "Background visualiser", page: "visualiser", status: "background.visualiser.enabled" },
      { type: "nav", icon: "widgets", label: "Desktop widgets", page: "deskWidgets", status: "background.desktopWidgets.enabled" },
      { type: "nav", icon: "desktop_windows", label: "Screens", subtext: "Which ones show them", page: "displayShell" }
    ]
  },
  {
    id: "assets", label: "Shell assets", icon: "image", category: "appearance",
    description: "Logo, gifs, profile picture",
    rows: [
      { type: "section", text: "Profile" },
      { type: "custom", comp: "asset", face: true, label: "Profile picture", subtext: "Shown on the dashboard and the lock screen" },
      { type: "section", text: "Logo" },
      { type: "custom", comp: "logoPicker" },
      { type: "section", text: "Power menu & animated graphics" },
      { type: "custom", comp: "asset", key: "session.gifPath", bundled: "assets/kurukuru.gif", label: "Power menu picture", subtext: "Shown between the power menu's buttons", title: "Select a session picture" },
      { type: "custom", comp: "asset", key: "dashboard.mediaGifPath", bundled: "assets/bongocat.gif", label: "Media gif", subtext: "Played on the dashboard's media tab", title: "Select a media picture" }
    ]
  },
  {
    id: "tokens", label: "Shell Tokens", icon: "tune", category: "appearance",
    description: "Modify interface spacing, rounding, and sizing",
    rows: [
      { type: "section", text: "Scaling & Density" },
      { type: "select", key: "appearance.scale.source", label: "Interface scale", subtext: "Default follows Omarchy's font size", options: [
        { value: "omarchy", label: "Default" },
        { value: "custom", label: "Custom" }
      ] },
      // On release: Settings re-lays itself out at the new size, which would
      // pull the slider out from under the pointer.
      { type: "slider", key: "appearance.scale.ui", when: { key: "appearance.scale.source", value: "custom" }, label: "UI scale", from: 0.7, to: 1.5, step: 0.05, unit: "%", commit: "release" },
      { type: "slider", key: "appearance.scale.font", label: "Font scale", from: 0.5, to: 1.5, step: 0.05, unit: "%", commit: "release" },
      { type: "slider", key: "appearance.scale.padding", label: "Padding scale", from: 0.5, to: 1.5, step: 0.05, unit: "%", commit: "release" },
      { type: "slider", key: "appearance.scale.spacing", label: "Spacing scale", from: 0.5, to: 1.5, step: 0.05, unit: "%", commit: "release" },
      { type: "slider", key: "appearance.scale.rounding", label: "Rounding scale", from: 0, to: 1.5, step: 0.05, unit: "%", commit: "release" },
      { type: "stepper", key: "bar.innerWidth", label: "Bar thickness (inner width)", subtext: "Base width/height of bar widgets before padding (px)", from: 28, to: 64, step: 2 },
      { type: "section", text: "General" },
      { type: "nav", icon: "rounded_corner", label: "Frame", subtext: "Border, rounding, blending", page: "frame" },
      { type: "nav", icon: "blur_on", label: "Glass", subtext: "Translucent drawers lit on the edge", page: "glass" },
      { type: "nav", icon: "animation", label: "Motion", page: "liquid", status: "motion" }
    ]
  },
  {
    id: "network", label: "Network", icon: "wifi", category: "connectivity",
    description: "Wi-Fi, ethernet",
    rows: [ { type: "custom", comp: "network" } ]
  },
  {
    id: "bluetooth", label: "Connected devices", icon: "devices_other", noFill: true, category: "connectivity",
    description: "Bluetooth, pairing",
    rows: [ { type: "custom", comp: "bluetooth" } ]
  },
  {
    id: "audio", label: "Audio", icon: "volume_up", category: "connectivity",
    description: "App volumes, sound devices",
    rows: [ { type: "custom", comp: "audio" } ]
  },
  {
    // Omacale's own: the screens and the selected one; the rest is on the
    // sub-pages below (display*), each reached from a row on the page.
    id: "display", label: "Display", icon: "monitor", category: "connectivity",
    description: "Arrangement, brightness, profiles, night light",
    rows: [ { type: "custom", comp: "display" } ]
  },
  {
    id: "updates", label: "Updates", icon: "update", category: "system",
    description: "Omarchy & Omacale updates",
    rows: [ { type: "custom", comp: "updates", search: [
      { type: "toggle", key: "updates.auto", label: "Check automatically in background", subtext: "Looks for Omarchy updates on a schedule, without installing" },
      { type: "select", key: "updates.interval", label: "Check interval", subtext: "How often to look for updates", options: [
        { value: "1", label: "Every 1 hour" }, { value: "6", label: "Every 6 hours" }, { value: "12", label: "Every 12 hours" }, { value: "24", label: "Every 24 hours" }
      ] }
    ] } ]
  },
  {
    id: "plugins", label: "Plugins", icon: "extension", category: "system",
    description: "Manage plugins",
    rows: [ { type: "custom", comp: "plugins" } ]
  },
  {
    id: "panels", label: "Panels", icon: "dock_to_bottom", category: "shell",
    description: "Dashboard, taskbar, launcher, sidebar",
    rows: [
      { type: "nav", icon: "dashboard", label: "Dashboard", page: "dashboard", status: "dashboard.enabled" },
      { type: "nav", icon: "dock_to_bottom", label: "Taskbar", page: "taskbar", status: "bar" },
      { type: "nav", icon: "apps", label: "Launcher", page: "launcher", status: "launcher.enabled" },
      { type: "nav", icon: "dock_to_right", label: "Sidebar", page: "sidebar", status: "sidebar.enabled" },
      { type: "nav", icon: "construction", label: "Utilities", page: "utilities", status: "utilities.enabled" },
      { type: "nav", icon: "queue_music", label: "Notch", page: "notch", status: "notch.enabled" },
      { type: "nav", icon: "tune", label: "OSD", page: "osd", status: "osd.enabled" },
      { type: "nav", icon: "power_settings_new", label: "Session", page: "session", status: "session.enabled" },
      { type: "nav", icon: "lock", label: "Lock screen", page: "lock", status: "lock.enabled" },
      { type: "nav", icon: "grid_view", label: "Overview", page: "overview", status: "overview.enabled" },
      { type: "nav", icon: "timer", label: "Focus timer", page: "focus", subtext: "Study sessions, breaks and subjects" }
    ]
  },
  {
    id: "apps", label: "Apps", icon: "apps", category: "shell",
    description: "Default apps, favourites, hidden apps",
    rows: [ { type: "custom", comp: "apps" } ]
  },
  {
    id: "hyprland", label: "Hyprland", icon: "layers", category: "shell",
    description: "Window manager configuration",
    rows: [
      { type: "nav", icon: "data_object", label: "Look'n'feel", subtext: "Caelestia's Hyprland styling to load", page: "looknfeel" },
      { type: "nav", icon: "keyboard", label: "Keybinds", subtext: "Omarchy-style bindings to copy", page: "keybinds" }
    ]
  },
  {
    id: "services", label: "Services", icon: "build", category: "shell",
    description: "Notifications, poll intervals, scroll steps",
    rows: [
      { type: "section", text: "Notifications" },
      { type: "nav", icon: "notifications", label: "Notifications", subtext: "Notifications, toasts, timeouts", page: "notifications" },
      { type: "section", text: "Polling" },
      { type: "stepper", key: "services.mediaUpdateInterval", label: "Media refresh", subtext: "How often the media position updates (ms)", from: 100, to: 2000, step: 50 },
      { type: "stepper", key: "services.resourceUpdateInterval", label: "System stats refresh", subtext: "CPU, memory and GPU update interval (ms)", from: 500, to: 10000, step: 500 },
      { type: "section", text: "Input increments" },
      { type: "stepper", key: "services.volumeStep", label: "Volume step", subtext: "Amount the volume changes per scroll (%)", from: 1, to: 50, step: 1 },
      { type: "section", text: "Lyrics" },
      { type: "select", key: "services.lyricsBackend", label: "Lyrics backend", subtext: "Auto adds word-by-word lyrics, and also sends what is playing to lyrics-api.boidu.dev and LyricsPlus", options: [
        { value: "auto", label: "Auto" },
        { value: "lrclib", label: "LRCLIB only" }
      ] }
    ]
  },
  {
    id: "region", label: "Language & region", icon: "globe", category: "shell",
    description: "Clock format, weather location, units",
    rows: [
      { type: "section", text: "Weather" },
      { type: "text", key: "general.weatherLocation", label: "Location", subtext: "City name; empty detects it from your IP", placeholder: "City" },
      { type: "section", text: "Units" },
      { type: "select", key: "general.units", label: "Units", subtext: "Temperature units", options: [
        { value: "metric", label: "Celsius" },
        { value: "imperial", label: "Fahrenheit" }
      ] },
      { type: "section", text: "Time & date" },
      { type: "toggle", key: "general.clock24", invert: true, label: "12-hour clock", subtext: "AM/PM everywhere: bar, dashboard, weather, notifications, keep awake, recordings" }
    ]
  },
  {
    id: "about", label: "About", icon: "info", category: "about",
    description: "System information, credits",
    rows: [ { type: "custom", comp: "about" } ]
  }
]

var subpages = {
  // ---- Wallpaper & style, Shell Tokens, Hyprland
  wallpapers: { title: "Wallpapers", rows: [ { type: "custom", comp: "wallpapers" } ] },
  colours: {
    title: "Colours",
    rows: [
      { type: "custom", comp: "preview", shell: true },
      { type: "nav", icon: "palette", label: "Themes", subtext: "Every installed Omarchy theme", page: "themes" },
      { type: "section", text: "Palette" },
      { type: "select", key: "appearance.palette", when: PRESET_DEFAULT, label: "Palette", subtext: "Material colours generated from a seed, or the Omarchy theme's own colours", options: [
        { value: "material", label: "Material" },
        { value: "omarchy", label: "Omarchy" }
      ] },
      { type: "custom", comp: "seeds", when: [{ key: "appearance.palette", value: "material" }, PRESET_DEFAULT] },
      { type: "custom", comp: "colourTune", when: [{ key: "appearance.palette", value: "omarchy" }, PRESET_DEFAULT], search: [
        { type: "colourTune", when: [{ key: "appearance.palette", value: "omarchy" }, PRESET_DEFAULT], label: "Tune colours", subtext: "Panel darkness, panel tint, accent softness, panel solidity, accent colour, second accent, auto-tune and reset for the active Omarchy theme" }
      ] },
      { type: "toggle", key: "appearance.seedFromWallpaper", when: [{ key: "appearance.palette", value: "material" }, PRESET_DEFAULT], label: "Follow wallpaper", subtext: "Take the seed colour from the current wallpaper. Only the shell changes, not the Omarchy theme; off brings your own seed back" },
      { type: "toggle", key: "appearance.seedFollowsTheme", when: [{ key: "appearance.palette", value: "material" }, { key: "appearance.seedFromWallpaper", value: false }], label: "Follow theme switches", subtext: "Switching Omarchy theme drops a custom seed picked under another theme" },
      { type: "toggle", key: "appearance.omarchySurfaces", when: { key: "appearance.palette", value: "material" }, label: "Colour Omarchy's menus too", subtext: "Omarchy's own menus, popups, notifications and pickers in these colours (a marked block in ~/.config/omarchy/shell.toml, removed when off). Their accent stays the theme's" },
      { type: "select", key: "appearance.variant", when: [{ key: "appearance.palette", value: "material" }, PRESET_DEFAULT], label: "Scheme", subtext: "How the palette is built from the seed colour", options: [
        { value: "tonalspot", label: "Tonal spot" },
        { value: "vibrant", label: "Vibrant" },
        { value: "expressive", label: "Expressive" },
        { value: "fidelity", label: "Fidelity" },
        { value: "content", label: "Content" },
        { value: "fruitsalad", label: "Fruit salad" },
        { value: "rainbow", label: "Rainbow" },
        { value: "neutral", label: "Neutral" },
        { value: "monochrome", label: "Monochrome" }
      ] },
      { type: "select", key: "appearance.mode", when: { key: "appearance.palette", value: "material" }, label: "Mode", subtext: "Light or dark surfaces", options: [
        { value: "auto", label: "Follow theme" },
        { value: "dark", label: "Dark" },
        { value: "light", label: "Light" }
      ] }
    ]
  },
  themes: { title: "Themes", rows: [ { type: "custom", comp: "wallpapers", themes: true } ] },
  // The frame's shape; islands and the shadow are on Wallpaper & style.
  frame: {
    title: "Frame",
    rows: [
      { type: "section", text: "Border" },
      // The frame is gone with islands: only its corner still shapes anything.
      { type: "slider", key: "border.thickness", when: ISLANDS_OFF, label: "Border thickness", from: 0, to: 30, step: 1, unit: "px" },
      { type: "slider", key: "border.rounding", label: "Corner rounding (at 100% scale)", from: 0, to: 48, step: 1, unit: "px" },
      { type: "slider", key: "border.smoothing", when: ISLANDS_OFF, label: "Drawer blending (at 100% scale)", from: 2, to: 40, step: 1, unit: "px" }
    ]
  },
  // Omacale's own (core/Glass.qml): Vitreus's glass on Caelestia's drawers.
  // Off, nothing on this page changes anything.
  glass: {
    title: "Glass",
    rows: [
      { type: "toggle", key: "glass.enabled", label: "Glass", subtext: "The frame and drawers turn to glass over Hyprland's blur, lit along their edge. Off, they are drawn as Caelestia's" },
      { type: "section", text: "Glass", when: GLASS_ON },
      { type: "slider", key: "glass.opacity", when: GLASS_ON, label: "Opacity", from: 0.3, to: 1, step: 0.01, unit: "%" },
      { type: "select", key: "glass.tone", when: GLASS_ON, label: "Tone", subtext: "Frosted glass lifts what is behind towards white, as Vitreus's does; smoked glass darkens it", options: [
        { value: "milk", label: "Frosted" },
        { value: "clear", label: "Clear" },
        { value: "smoke", label: "Smoked" }
      ] },
      { type: "slider", key: "glass.toneAmount", when: [GLASS_ON, { key: "glass.tone", value: "milk" }], hide: true, label: "Frost", from: 0, to: 1, step: 0.05, unit: "%" },
      { type: "slider", key: "glass.toneAmount", when: [GLASS_ON, { key: "glass.tone", value: "smoke" }], hide: true, label: "Smoke", from: 0, to: 1, step: 0.05, unit: "%" },
      { type: "section", text: "Lens", when: GLASS_ON },
      { type: "toggle", key: "glass.lens", when: GLASS_ON, label: "Real glass", subtext: "The glass shows what is behind it itself -- the wallpaper and the windows, rebuilt from their own captures -- bent at the edge, frosted its own way, toned and magnified. Off, it is a tint over Hyprland's blur" },
      { type: "slider", key: "glass.lensFrost", when: [GLASS_ON, { key: "glass.lens", value: true }], label: "Frost", subtext: "0 is clear glass", from: 0, to: 1, step: 0.05, unit: "%" },
      { type: "slider", key: "glass.refraction", when: [GLASS_ON, { key: "glass.lens", value: true }], label: "Refraction", from: 0, to: 2, step: 0.05, unit: "x" },
      { type: "slider", key: "glass.dispersion", when: [GLASS_ON, { key: "glass.lens", value: true }], label: "Colour fringes", from: 0, to: 1, step: 0.05, unit: "%" },
      { type: "slider", key: "glass.dome", when: [GLASS_ON, { key: "glass.lens", value: true }], label: "Magnify", from: 0, to: 1, step: 0.05, unit: "%" },
      { type: "toggle", key: "glass.motion", when: [GLASS_ON, { key: "glass.lens", value: true }], label: "Liquid while moving", subtext: "A drawer or card that moves bends and splits the light harder for a moment, and settles as it stops" },
      { type: "toggle", key: "glass.nested", when: [GLASS_ON, { key: "glass.lens", value: true }], label: "Glass cards", subtext: "The cards in a drawer are clear glass of their own, bending the drawer's glass along their edge. Off, they are a tint" },
      { type: "slider", key: "glass.bevel", when: GLASS_ON, label: "Bevel", from: 6, to: 40, step: 1, unit: "px" },
      { type: "section", text: "Hyprland's blur", when: GLASS_ON },
      { type: "toggle", key: "glass.tuneBlur", when: GLASS_ON, label: "Tune Hyprland's blur for glass", subtext: "Behind the toasts, and the glass without the lens. While glass is on: no grain, natural colour, the frost below. Your own blur settings come back when it is off" },
      { type: "slider", key: "glass.frost", when: [GLASS_ON, { key: "glass.tuneBlur", value: true }], label: "Blur", from: 1, to: 12, step: 1 },
      { type: "section", text: "Light", when: GLASS_ON },
      { type: "slider", key: "glass.light", when: GLASS_ON, label: "Edge light", from: 0, to: 2, step: 0.05, unit: "x" },
      { type: "toggle", key: "glass.pointer", when: GLASS_ON, label: "Light follows the pointer", subtext: "Over a drawer the light comes from the pointer instead of the top left" }
    ]
  },
  // Omacale's own (core/Liquid.qml, core/Morph.qml): liquid or morph motion on
  // Caelestia's drawers. On Caelestia's, nothing on this page changes anything.
  liquid: {
    title: "Motion",
    rows: [
      { type: "custom", comp: "liquidPreview" },
      { type: "custom", comp: "motionStyle", label: "Style", subtext: "How drawers come and go: Caelestia's curves, liquid springs, or morph: one panel at a time, reshaping into the next", options: [
        { value: "caelestia", label: "Caelestia" },
        { value: "liquid", label: "Liquid" },
        { value: "morph", label: "Morph" }
      ] },
      { type: "section", text: "Timing" },
      { type: "slider", key: "appearance.animScale", label: "Animation duration", from: 0.25, to: 2, step: 0.05, unit: "x" },
      { type: "slider", key: "appearance.deformScale", label: "Drawer stretch", from: 0, to: 3, step: 0.1, unit: "x" },
      { type: "slider", key: "appearance.scrollSpeed", label: "Scroll speed", from: 0.5, to: 4, step: 0.25, unit: "x" },
      { type: "section", text: "Springs", when: LIQUID_ON, hide: true },
      { type: "custom", comp: "liquidPreset", when: LIQUID_ON, hide: true, label: "Preset", subtext: "How lively the springs are", options: [
        { value: "subtle", label: "Subtle" },
        { value: "balanced", label: "Balanced" },
        { value: "bouncy", label: "Bouncy" },
        { value: "custom", label: "Custom" }
      ] },
      { type: "select", key: "liquid.style", when: LIQUID_ON, hide: true, label: "Drawers come out", subtext: "Slide out of the frame, or grow out of it from a narrow drop (the sidebar, utilities, Settings and the overview keep their own way)", options: [
        { value: "slide", label: "Slide" },
        { value: "drop", label: "Drop" }
      ] },
      { type: "section", text: "Custom", when: LIQUID_CUSTOM, hide: true },
      { type: "slider", key: "liquid.stiffness", when: LIQUID_CUSTOM, hide: true, label: "Stiffness", from: 60, to: 600, step: 5 },
      { type: "slider", key: "liquid.damping", when: LIQUID_CUSTOM, hide: true, label: "Damping", from: 4, to: 60, step: 1 },
      { type: "slider", key: "liquid.bulge", when: LIQUID_CUSTOM, hide: true, label: "Overshoot bulge", from: 0, to: 2, step: 0.05, unit: "x" },
      { type: "slider", key: "liquid.neckWidth", when: LIQUID_CUSTOM, hide: true, label: "Neck width (at 100% scale)", from: 0, to: 60, step: 1, unit: "px" },
      { type: "slider", key: "liquid.narrow", when: LIQUID_CUSTOM, hide: true, label: "Narrower on the way", from: 0, to: 0.3, step: 0.01, unit: "%" },
      { type: "slider", key: "liquid.sag", when: LIQUID_CUSTOM, hide: true, label: "Sag on landing", from: 0, to: 600, step: 10 },
      { type: "slider", key: "liquid.wobble", when: LIQUID_CUSTOM, hide: true, label: "Wobble on landing", from: 0, to: 800, step: 10 },
      { type: "section", text: "Shape", when: LIQUID_ON, hide: true },
      { type: "toggle", key: "liquid.neck", when: LIQUID_ON, hide: true, label: "Liquid neck", subtext: "A moving drawer is joined to the frame by a neck that is thickest halfway" },
      { type: "toggle", key: "liquid.rounding", when: LIQUID_ON, hide: true, label: "Round as a drop", subtext: "A drawer starts round and squares up as it grows" },
      { type: "section", text: "Drawers", when: LIQUID_ON, hide: true },
      { type: "toggle", key: "liquid.drawers.dashboard", when: LIQUID_ON, hide: true, label: "Dashboard" },
      { type: "toggle", key: "liquid.drawers.launcher", when: LIQUID_ON, hide: true, label: "Launcher", subtext: "And the clipboard preview beside it" },
      { type: "toggle", key: "liquid.drawers.popouts", when: LIQUID_ON, hide: true, label: "Bar popouts" },
      { type: "toggle", key: "liquid.drawers.sidebar", when: LIQUID_ON, hide: true, label: "Sidebar", subtext: "Its spring and neck; it keeps its shape, which utilities share" },
      { type: "toggle", key: "liquid.drawers.utilities", when: LIQUID_ON, hide: true, label: "Utilities" },
      { type: "toggle", key: "liquid.drawers.session", when: LIQUID_ON, hide: true, label: "Session menu" },
      { type: "toggle", key: "liquid.drawers.osd", when: LIQUID_ON, hide: true, label: "OSD" },
      { type: "toggle", key: "liquid.drawers.settings", when: LIQUID_ON, hide: true, label: "Settings" },
      { type: "toggle", key: "liquid.drawers.overview", when: LIQUID_ON, hide: true, label: "Overview" },
      { type: "section", text: "Detach", when: LIQUID_ON, hide: true },
      { type: "toggle", key: "liquid.detach.neckBreak", when: LIQUID_ON, hide: true, label: "Neck break", subtext: "The window info panel and Settings stay joined to the bar by a thread that stretches and snaps" },
      { type: "toggle", key: "liquid.detach.ripples", when: [LIQUID_ON, { key: "liquid.detach.neckBreak", value: true }], hide: true, label: "Ripples", subtext: "Two ripples run along the bar where it snapped" },
      { type: "toggle", key: "liquid.detach.stray", when: [LIQUID_ON, { key: "liquid.detach.neckBreak", value: true }], hide: true, label: "Stray drop", subtext: "A small drop is left hanging for a moment" }
    ]
  },
  keybinds: { title: "Keybinds", rows: [ { type: "custom", comp: "keybinds" } ] },
  looknfeel: { title: "Look'n'feel", rows: [ { type: "custom", comp: "looknfeel" } ] },
  // ---- Background elements
  // The fork's pages/background/DesktopClockPage.qml.
  deskClock: {
    title: "Desktop clock",
    rows: [
      { type: "section", text: "General" },
      { type: "toggle", key: "background.desktopClock.enabled", label: "Enable desktop clock" },
      { type: "custom", comp: "arrange", when: CLOCK_ON, label: "Edit on desktop", subtext: "Unlock desktop clock and widgets for dragging" },
      { type: "custom", comp: "resetButton", when: CLOCK_ON, label: "Reset desktop position", keys: ["background.desktopClock.x", "background.desktopClock.y"] },
      { type: "section", text: "Appearance" },
      { type: "select", key: "background.desktopClock.style", when: CLOCK_ON, label: "Clock style", options: [
        { value: "classic", label: "Classic" },
        { value: "cookie", label: "Cookie" },
        { value: "pixel", label: "Pixel" },
        { value: "stacked", label: "Stacked" },
        { value: "smooth", label: "Smooth" }
      ] },
      { type: "select", key: "background.desktopClock.surfaceStyle", when: CLOCK_COOKIE, hide: true, label: "Surface style", options: [
        { value: "glass", label: "Glass" },
        { value: "blur", label: "Blur" },
        { value: "material", label: "Material" }
      ] },
      { type: "select", key: "background.desktopClock.position", reset: { "background.desktopClock.x": -1, "background.desktopClock.y": -1 }, when: CLOCK_ON, label: "Position", options: [
        { value: "top-left", label: "Top left" },
        { value: "top-center", label: "Top centre" },
        { value: "top-right", label: "Top right" },
        { value: "middle-left", label: "Middle left" },
        { value: "middle-center", label: "Centre" },
        { value: "middle-right", label: "Middle right" },
        { value: "bottom-left", label: "Bottom left" },
        { value: "bottom-center", label: "Bottom centre" },
        { value: "bottom-right", label: "Bottom right" }
      ] },
      { type: "slider", key: "background.desktopClock.scale", when: CLOCK_ON, label: "Scale", from: 0.5, to: 3, step: 0.05, unit: "x", decimals: 2 },
      { type: "section", text: "Style options" },
      { type: "toggle", key: "background.desktopClock.options.showSeconds", when: CLOCK_SECONDS, hide: true, label: "Show seconds" },
      { type: "toggle", key: "background.desktopClock.options.showDate", when: CLOCK_DATE, hide: true, label: "Show date" },
      { type: "select", key: "background.desktopClock.options.colorRole", when: CLOCK_CLASSIC, hide: true, label: "Accent color", options: CLOCK_CLASSIC_ROLES },
      { type: "toggle", key: "background.desktopClock.invertColors", when: CLOCK_ON, label: "Invert colors", subtext: "Invert the clock color when using light wallpaper" },
      { type: "select", key: "background.desktopClock.options.shape", when: CLOCK_COOKIE, hide: true, label: "Shape", options: COOKIE_SHAPES },
      { type: "toggle", key: "background.desktopClock.options.constantlyRotate", when: CLOCK_COOKIE, hide: true, label: "Constantly rotate", subtext: "Slowly turn the dial shape (stops in Game Mode or under tiled windows)" },
      { type: "toggle", key: "background.desktopClock.options.timeIndicators", when: CLOCK_COOKIE, hide: true, label: "Time indicators", subtext: "Large faint hours and minutes behind the hands" },
      { type: "select", key: "background.desktopClock.options.hourHandStyle", when: CLOCK_COOKIE, hide: true, label: "Hour hand", options: [
        { value: "classic", label: "Classic" },
        { value: "fill", label: "Fill" },
        { value: "hollow", label: "Hollow" },
        { value: "hide", label: "Hidden" }
      ] },
      { type: "select", key: "background.desktopClock.options.minuteHandStyle", when: CLOCK_COOKIE, hide: true, label: "Minute hand", options: [
        { value: "classic", label: "Classic" },
        { value: "thin", label: "Thin" },
        { value: "medium", label: "Medium" },
        { value: "bold", label: "Bold" },
        { value: "hide", label: "Hidden" }
      ] },
      { type: "select", key: "background.desktopClock.options.secondHandStyle", when: CLOCK_COOKIE, hide: true, label: "Second hand", options: [
        { value: "line", label: "Line" },
        { value: "dot", label: "Dot" },
        { value: "both", label: "Line and dot" },
        { value: "hide", label: "Hidden" }
      ] },
      { type: "select", key: "background.desktopClock.options.dialNumberStyle", when: CLOCK_COOKIE, hide: true, label: "Dial markings", options: [
        { value: "full", label: "Full ticks" },
        { value: "dots", label: "Dots" },
        { value: "numbers", label: "Numbers" },
        { value: "none", label: "None" }
      ] },
      { type: "select", key: "background.desktopClock.options.dateStyle", when: CLOCK_COOKIE, hide: true, label: "Date badge", options: [
        { value: "bubble", label: "Bubble" },
        { value: "rect", label: "Filled pill" },
        { value: "border", label: "Outlined pill" },
        { value: "hide", label: "Hidden" }
      ] },
      { type: "select", key: "background.desktopClock.options.orientation", when: CLOCK_PIXEL, hide: true, label: "Orientation", options: [
        { value: "vertical", label: "Vertical" },
        { value: "horizontal", label: "Horizontal" }
      ] },
      { type: "select", key: "background.desktopClock.options.font", when: CLOCK_PIXEL, hide: true, label: "Font", options: [
        { value: "gsans", label: "Google Sans Flex" },
        { value: "clock", label: "Rubik" }
      ] },
      { type: "select", key: "background.desktopClock.options.boldColor", when: CLOCK_PIXEL, hide: true, label: "Bold digit color", options: CLOCK_ROLES },
      { type: "select", key: "background.desktopClock.options.softColor", when: CLOCK_PIXEL, hide: true, label: "Soft digit color", options: CLOCK_ROLES },
      { type: "select", key: "background.desktopClock.options.alignment", when: CLOCK_STACKED, hide: true, label: "Alignment", options: [
        { value: "left", label: "Left" },
        { value: "center", label: "Centre" },
        { value: "right", label: "Right" }
      ] },
      { type: "select", key: "background.desktopClock.options.weight", when: CLOCK_STACKED, hide: true, label: "Time weight", options: CLOCK_WEIGHTS },
      { type: "select", key: "background.desktopClock.options.labelFontWeight", when: CLOCK_STACKED, hide: true, label: "Label weight", options: CLOCK_WEIGHTS },
      { type: "select", key: "background.desktopClock.options.timeColor", when: CLOCK_STACKED, hide: true, label: "Time color", options: CLOCK_ROLES },
      { type: "select", key: "background.desktopClock.options.labelColor", when: CLOCK_STACKED, hide: true, label: "Date color", options: CLOCK_ROLES },
      { type: "stepper", key: "background.desktopClock.options.fontSize", when: CLOCK_STACKED, hide: true, label: "Time font size", from: 36, to: 160, step: 4 },
      { type: "stepper", key: "background.desktopClock.options.labelFontSize", when: CLOCK_STACKED, hide: true, label: "Date font size", from: 16, to: 96, step: 2 },
      { type: "toggle", key: "background.desktopClock.options.showDateAndWeather", when: CLOCK_SMOOTH, hide: true, label: "Show date and weather" },
      { type: "select", key: "background.desktopClock.options.timeColor", when: CLOCK_SMOOTH, hide: true, label: "Time color", options: CLOCK_SMOOTH_ROLES },
      { type: "section", text: "Background" },
      { type: "toggle", key: "background.desktopClock.background.enabled", when: CLOCK_ON, label: "Card background", subtext: "Draw the clock on a rounded plate" },
      { type: "slider", key: "background.desktopClock.background.opacity", when: { key: "background.desktopClock.background.enabled", value: true }, label: "Opacity", from: 0, to: 1, step: 0.01, unit: "%" },
      { type: "toggle", key: "background.desktopClock.background.blur", when: { key: "background.desktopClock.background.enabled", value: true }, label: "Blur", subtext: "Blur the wallpaper behind the plate" },
      { type: "section", text: "Shadow" },
      { type: "toggle", key: "background.desktopClock.shadow.enabled", when: CLOCK_ON, label: "Enable shadow" },
      { type: "slider", key: "background.desktopClock.shadow.opacity", when: { key: "background.desktopClock.shadow.enabled", value: true }, label: "Opacity", from: 0, to: 1, step: 0.01, unit: "%" },
      { type: "slider", key: "background.desktopClock.shadow.blur", when: { key: "background.desktopClock.shadow.enabled", value: true }, label: "Blur strength", from: 0, to: 1, step: 0.01, unit: "%" }
    ]
  },
  // The fork's pages/background/DesktopLyricsPage.qml.
  deskLyrics: {
    title: "Desktop lyrics",
    rows: [
      { type: "section", text: "General" },
      { type: "toggle", key: "background.desktopLyrics.enabled", label: "Enable desktop lyrics" },
      { type: "custom", comp: "arrange", when: LYRICS_ON, label: "Edit on desktop", subtext: "Unlock desktop lyrics and widgets for dragging" },
      { type: "toggle", key: "background.desktopLyrics.overlay", when: LYRICS_ON, label: "Overlay lyrics", subtext: "Render lyrics on top of all windows" },
      { type: "toggle", key: "background.desktopLyrics.autoHideFullscreen", when: LYRICS_ON, label: "Auto-hide for fullscreen windows", subtext: "Hide lyrics when a window is fullscreen" },
      { type: "toggle", key: "background.desktopLyrics.autoHideTiled", when: LYRICS_ON, label: "Auto-hide for tiled windows", subtext: "Hide lyrics when tiled windows are open" },
      { type: "custom", comp: "resetButton", when: LYRICS_ON, label: "Reset desktop position", keys: ["background.desktopLyrics.x", "background.desktopLyrics.y"] },
      { type: "section", text: "Appearance & layout" },
      { type: "select", key: "background.desktopLyrics.style", when: LYRICS_ON, label: "Style", options: [
        { value: "apple", label: "Apple flow" },
        { value: "neon", label: "Neon glow" },
        { value: "minimal", label: "Minimal" },
        { value: "editorial", label: "Editorial" }
      ] },
      { type: "select", key: "background.desktopLyrics.position", reset: { "background.desktopLyrics.x": -1, "background.desktopLyrics.y": -1 }, when: LYRICS_ON, label: "Position", options: [
        { value: "top-left", label: "Top left" },
        { value: "top-center", label: "Top centre" },
        { value: "top-right", label: "Top right" },
        { value: "middle-left", label: "Middle left" },
        { value: "middle-center", label: "Centre" },
        { value: "middle-right", label: "Middle right" },
        { value: "bottom-left", label: "Bottom left" },
        { value: "bottom-center", label: "Bottom centre" },
        { value: "bottom-right", label: "Bottom right" }
      ] },
      { type: "select", key: "background.desktopLyrics.alignment", when: LYRICS_ON, label: "Text alignment", options: [
        { value: "0", label: "Left" },
        { value: "1", label: "Centre" },
        { value: "2", label: "Right" }
      ] },
      { type: "select", key: "background.desktopLyrics.options.verticalAnchor", when: LYRICS_ON, label: "Active line anchor", options: [
        { value: "top", label: "Top" },
        { value: "center", label: "Centre" },
        { value: "bottom", label: "Bottom" }
      ] },
      { type: "stepper", key: "background.desktopLyrics.width", when: LYRICS_ON, label: "Box width", subtext: "Horizontal width of the lyrics box (px)", from: 260, to: 1100, step: 20 },
      { type: "slider", key: "background.desktopLyrics.scale", when: LYRICS_ON, label: "Scale", from: 0.6, to: 2.4, step: 0.05, unit: "×", decimals: 2 },
      { type: "select", key: "background.desktopLyrics.options.lineCount", when: LYRICS_ON, label: "Visible lines", options: [
        { value: "0", label: "Auto (by style)" },
        { value: "1", label: "1 line" },
        { value: "3", label: "3 lines" },
        { value: "5", label: "5 lines" }
      ] },
      { type: "section", text: "Typography & colors" },
      { type: "select", key: "background.desktopLyrics.options.fontFamily", when: LYRICS_ON, label: "Font", options: [
        { value: "body", label: "Body" },
        { value: "clock", label: "Clock" },
        { value: "mono", label: "Mono" }
      ] },
      { type: "select", key: "background.desktopLyrics.options.fontWeight", when: LYRICS_ON, label: "Font weight", options: [
        { value: "regular", label: "Regular" },
        { value: "medium", label: "Medium" },
        { value: "demibold", label: "DemiBold" },
        { value: "bold", label: "Bold" },
        { value: "black", label: "Black" }
      ] },
      { type: "select", key: "background.desktopLyrics.options.activeColor", when: LYRICS_ON, label: "Active line color", options: LYRICS_ROLES },
      { type: "select", key: "background.desktopLyrics.options.unsungColor", when: LYRICS_ON, label: "Unsung color", options: LYRICS_ROLES },
      { type: "select", key: "background.desktopLyrics.options.inactiveColor", when: LYRICS_ON, label: "Inactive line color", options: LYRICS_ROLES },
      { type: "toggle", key: "background.desktopLyrics.invertColors", when: LYRICS_ON, label: "Invert colors", subtext: "Use the container colours over a bright (or, in light mode, dark) wallpaper" },
      { type: "section", text: "Karaoke & effects" },
      { type: "toggle", key: "background.desktopLyrics.options.wordLift", when: LYRICS_ON, label: "Word lift", subtext: "Gently float active words upward while singing" },
      { type: "toggle", key: "background.desktopLyrics.options.depthBlur", when: LYRICS_ON, label: "Depth blur", subtext: "Softly blur inactive lines for depth" },
      { type: "toggle", key: "background.desktopLyrics.options.fadeEdges", when: LYRICS_ON, label: "Fade top/bottom edges", subtext: "Smoothly fade lyrics near the top and bottom edges" },
      { type: "toggle", key: "background.desktopLyrics.options.showInstrumentalDots", when: LYRICS_ON, label: "Instrumental dots", subtext: "Show pulsing dots during instrumental breaks" },
      { type: "toggle", key: "background.desktopLyrics.options.showBackingVocals", when: LYRICS_ON, label: "Backing vocals", subtext: "Show parenthetical or secondary vocal lines" },
      { type: "toggle", key: "background.desktopLyrics.options.duetOppositeAlign", when: LYRICS_ON, label: "Duet opposite alignment", subtext: "Align alternating singers to opposite sides" },
      { type: "select", key: "background.desktopLyrics.options.secondaryTextMode", when: LYRICS_ON, label: "Secondary subtitle", subtext: "Translation or romanization shown under each line", options: [
        { value: "off", label: "Off" },
        { value: "auto", label: "Auto" },
        { value: "translation", label: "Translation" },
        { value: "romanization", label: "Romanization" }
      ] },
      { type: "toggle", key: "background.desktopLyrics.options.lineSyncedSweep", when: LYRICS_ON, label: "Line-synced sweep", subtext: "Simulate a smooth sweep across line-synced lyrics" },
      { type: "section", text: "Background" },
      { type: "toggle", key: "background.desktopLyrics.background.enabled", when: LYRICS_ON, label: "Card background", subtext: "Draw the lyrics on a rounded plate" },
      { type: "select", key: "background.desktopLyrics.surfaceStyle", when: LYRICS_BG, label: "Surface style", options: [
        { value: "glass", label: "Glass" },
        { value: "blur", label: "Blur" },
        { value: "material", label: "Material" }
      ] },
      { type: "slider", key: "background.desktopLyrics.background.opacity", when: LYRICS_BG, label: "Opacity", from: 0, to: 1, step: 0.01, unit: "%" },
      { type: "section", text: "Shadow" },
      { type: "toggle", key: "background.desktopLyrics.shadow.enabled", when: LYRICS_ON, label: "Enable shadow" },
      { type: "slider", key: "background.desktopLyrics.shadow.opacity", when: LYRICS_SHADOW, label: "Opacity", from: 0, to: 1, step: 0.01, unit: "%" },
      { type: "slider", key: "background.desktopLyrics.shadow.blur", when: LYRICS_SHADOW, label: "Blur strength", from: 0, to: 1, step: 0.01, unit: "%" }
    ]
  },
  // The fork's pages/background/VisualiserPage.qml.
  visualiser: {
    title: "Background visualiser",
    rows: [
      { type: "custom", comp: "visualiserPreview" },
      { type: "section", text: "General" },
      { type: "toggle", key: "background.visualiser.enabled", label: "Enable background visualiser" },
      { type: "toggle", key: "background.visualiser.autoHide", when: VIS_ON, label: "Auto-hide visualiser", subtext: "Hide visualiser when a tiled window is open" },
      { type: "toggle", key: "background.visualiser.blur", when: VIS_ON, label: "Blur background", subtext: "Blur the wallpaper behind the visualiser" },
      { type: "section", text: "Style & Options" },
      { type: "select", key: "background.visualiser.style", when: VIS_ON, label: "Visualiser style", options: [
        { value: "aurora", label: "Aurora Waves" },
        { value: "bars", label: "Bars" },
        { value: "wave", label: "Smooth Wave" },
        { value: "dots", label: "Floating Dots" },
        { value: "glow", label: "Ambient Edge Glow" }
      ] },
      { type: "stepper", key: "background.visualiser.options.auroraLayers", when: visStyle("aurora"), hide: true, label: "Ribbon layers", from: 2, to: 4, step: 1 },
      { type: "slider", key: "background.visualiser.options.auroraSpeed", when: visStyle("aurora"), hide: true, label: "Flow speed", from: 0.2, to: 2.5, step: 0.01, unit: "x", decimals: 2 },
      { type: "slider", key: "background.visualiser.options.auroraShimmer", when: visStyle("aurora"), hide: true, label: "Curtain shimmer", from: 0, to: 1, step: 0.01, unit: "%" },
      { type: "slider", key: "background.visualiser.rounding", when: visStyle("bars"), hide: true, label: "Rounding", from: 0, to: 10, step: 0.1, decimals: 1 },
      { type: "slider", key: "background.visualiser.spacing", when: visStyle("bars"), hide: true, label: "Spacing", from: 0, to: 10, step: 0.1, decimals: 1 },
      { type: "toggle", key: "background.visualiser.options.peakCaps", when: visStyle("bars"), hide: true, label: "Peak-hold caps", subtext: "Floating caps that ease down with gravity" },
      { type: "stepper", key: "background.visualiser.options.waveLayers", when: visStyle("wave"), hide: true, label: "Wave layers", from: 1, to: 3, step: 1 },
      { type: "slider", key: "background.visualiser.options.waveFill", when: visStyle("wave"), hide: true, label: "Fill opacity", from: 0.1, to: 0.95, step: 0.01, unit: "%" },
      { type: "slider", key: "background.visualiser.options.waveCrest", when: visStyle("wave"), hide: true, label: "Crest thickness", from: 0.5, to: 6, step: 0.1, unit: "px", decimals: 1 },
      { type: "slider", key: "background.visualiser.options.dotSize", when: visStyle("dots"), hide: true, label: "Dot size", from: 0.4, to: 2.5, step: 0.1, unit: "x", decimals: 1 },
      { type: "toggle", key: "background.visualiser.options.dotTrails", when: visStyle("dots"), hide: true, label: "Vertical trails", subtext: "Soft vertical light trails below each orb" },
      { type: "slider", key: "background.visualiser.options.glowSpread", when: visStyle("glow"), hide: true, label: "Glow spread", from: 0.25, to: 1.5, step: 0.01, unit: "x", decimals: 2 },
      { type: "toggle", key: "background.visualiser.options.glowAllEdges", when: visStyle("glow"), hide: true, label: "All-edges frame", subtext: "Wrap reactive glow around all four screen edges" },
      { type: "stepper", key: "services.visualiserBars", label: "Visualiser bars", subtext: "Frequency resolution across all audio visualisers", from: 10, to: 120, step: 2 },
      { type: "section", text: "Layout & Positioning" },
      { type: "select", key: "background.visualiser.position", when: VIS_ON, label: "Position", options: [
        { value: "bottom", label: "Bottom" }, { value: "top", label: "Top" }, { value: "left", label: "Left" }, { value: "right", label: "Right" }, { value: "center", label: "Center" }
      ] },
      { type: "select", key: "background.visualiser.layout", when: VIS_ON, label: "Arrangement", options: [
        { value: "split", label: "Split (Center gap)" }, { value: "symmetric", label: "Symmetric (No gap)" }, { value: "full", label: "Full width" }
      ] },
      { type: "slider", key: "background.visualiser.centerGap", when: [VIS_ON, { key: "background.visualiser.layout", value: "split" }], hide: true, label: "Center gap", from: 0, to: 0.8, step: 0.01, unit: "%" },
      { type: "toggle", key: "background.visualiser.mirrored", when: VIS_FLAT, label: "Mirrored symmetry", subtext: "Mirror displacement symmetrically across the baseline" },
      { type: "slider", key: "background.visualiser.heightScale", when: VIS_ON, label: "Height / Reach", from: 0.1, to: 0.7, step: 0.01, unit: "%" },
      { type: "slider", key: "background.visualiser.opacity", when: VIS_ON, label: "Opacity", from: 0.1, to: 1, step: 0.01, unit: "%" },
      { type: "section", text: "Colors & Polish" },
      { type: "select", key: "background.visualiser.gradientMode", when: VIS_ON, label: "Gradient mode", options: [
        { value: "tritone", label: "Tri-Tone Blend" }, { value: "vertical", label: "Vertical" }, { value: "horizontal", label: "Horizontal" }, { value: "amplitude", label: "Amplitude" }
      ] },
      { type: "select", key: "background.visualiser.primaryColorRole", when: VIS_ON, label: "Primary M3 color", options: VIS_ROLES },
      { type: "select", key: "background.visualiser.secondaryColorRole", when: VIS_ON, label: "Secondary M3 color", options: VIS_ROLES },
      { type: "select", key: "background.visualiser.accentColorRole", when: VIS_ON, label: "Accent M3 color", options: VIS_ROLES },
      { type: "slider", key: "background.visualiser.glow", when: VIS_ON, label: "Glow intensity", from: 0, to: 1, step: 0.01, unit: "%" },
      { type: "section", text: "Audio Physics & Idle" },
      { type: "slider", key: "background.visualiser.sensitivity", when: VIS_ON, label: "Sensitivity", from: 0.2, to: 3, step: 0.01, unit: "x", decimals: 2 },
      { type: "slider", key: "background.visualiser.attackMs", when: VIS_ON, label: "Attack speed", from: 15, to: 250, step: 1, unit: "ms", decimals: 0 },
      { type: "slider", key: "background.visualiser.decayMs", when: VIS_ON, label: "Decay speed", from: 60, to: 600, step: 1, unit: "ms", decimals: 0 },
      { type: "slider", key: "background.visualiser.beatReactivity", when: VIS_ON, label: "Beat reactivity", from: 0, to: 1, step: 0.01, unit: "%" },
      { type: "toggle", key: "background.visualiser.monstercat", when: VIS_ON, label: "Monstercat smoothing", subtext: "Blend adjacent frequency bars into smoother envelopes" },
      { type: "select", key: "background.visualiser.idleMode", when: VIS_ON, label: "Idle behavior", options: [
        { value: "ambient", label: "Match style (Ambient drift)" }, { value: "fade", label: "Fade out" }, { value: "flat", label: "Flat resting" }
      ] },
      { type: "slider", key: "background.visualiser.idleTimeout", when: [VIS_ON, { key: "background.visualiser.idleMode", values: ["ambient", "fade"] }], hide: true, label: "Silence delay", from: 1, to: 15, step: 0.1, unit: "s", decimals: 1 },
      { type: "custom", comp: "resetButton", when: VIS_ON, label: "Reset to defaults", prefix: "background.visualiser", except: ["enabled"] }
    ]
  },
  // The fork's pages/background/DesktopWidgetsPage.qml.
  deskWidgets: {
    title: "Desktop widgets",
    rows: [
      { type: "section", text: "General" },
      { type: "toggle", key: "background.desktopWidgets.enabled", label: "Enabled", subtext: "Show widget cards on the desktop" },
      { type: "custom", comp: "arrange", when: WIDGETS_ON, label: "Edit layout on desktop", subtext: "Unlock widgets on the desktop to drag and resize them directly" },
      { type: "toggle", key: "background.desktopWidgets.hideWithWindows", when: WIDGETS_ON, label: "Hide when windows are open", subtext: "Fade the widget cards out while the workspace has windows on it" },
      { type: "select", key: "background.desktopWidgets.surfaceStyle", when: WIDGETS_ON, label: "Surface style", options: [
        { value: "glass", label: "Glass" },
        { value: "blur", label: "Blur" },
        { value: "material", label: "Material" }
      ] },
      { type: "toggle", key: "background.desktopWidgets.blur", when: WIDGETS_ON, label: "Blur background", subtext: "Blur the wallpaper behind Glass cards" },
      { type: "stepper", key: "background.desktopWidgets.opacity", when: WIDGETS_ON, label: "Card opacity", subtext: "How opaque the card backgrounds are (%)", from: 10, to: 100, step: 5, scale: 100 },
      { type: "slider", key: "background.desktopWidgets.scale", when: WIDGETS_ON, label: "Widget scale", from: 0.7, to: 1.5, step: 0.05, unit: "x", decimals: 2, commit: "release" },
      { type: "select", key: "background.desktopWidgets.position", when: WIDGETS_ON, label: "Default corner position", options: [
        { value: "top-left", label: "Top left" },
        { value: "top-right", label: "Top right" },
        { value: "bottom-left", label: "Bottom left" },
        { value: "bottom-right", label: "Bottom right" }
      ] },
      { type: "stepper", key: "background.desktopWidgets.columns", when: WIDGETS_ON, label: "Columns", subtext: "Number of widget columns when unplaced", from: 1, to: 6, step: 1 },
      { type: "custom", comp: "resetButton", when: WIDGETS_ON, label: "Reset all positions", widgets: true },
      { type: "section", text: "Widget list" },
      { type: "custom", comp: "widgetList", when: WIDGETS_ON },
      { type: "custom", comp: "widgetOptions", when: WIDGETS_ON }
    ]
  },
  // ---- Settings › Display's sub-pages (pages/Display*.qml); every display
  // setting lives here, other pages link to them.
  displayProfiles: { title: "Profiles", rows: [
    { type: "custom", comp: "displayProfiles" },
    { type: "section", text: "Connecting a screen" },
    { type: "toggle", key: "display.quickOnConnect", label: "Ask what to do", subtext: "Extend / Mirror / Only laptop / Only external when a screen is plugged in (also the optional display key, Settings › Keybinds)" }
  ] },
  displayWorkspaces: { title: "Workspaces", rows: [ { type: "custom", comp: "displayWorkspaces" } ] },
  displayBrightness: { title: "Brightness", rows: [
    { type: "custom", comp: "displayBrightnessList" },
    { type: "section", text: "Together" },
    { type: "toggle", key: "display.linkBrightness", label: "Same brightness on every screen", subtext: "One slider and the bar's scroll move every screen; the brightness keys too with their optional binds (Settings › Keybinds)" },
    { type: "section", text: "Scrolling on the bar" },
    { type: "toggle", key: "bar.scroll.brightness", label: "Scroll to change brightness", subtext: "The bottom half of the bar changes the brightness of the screen it is on" },
    { type: "stepper", key: "services.brightnessStep", label: "Brightness step", subtext: "How much one scroll changes it (%)", from: 1, to: 50, step: 1 }
  ] },
  displayNight: { title: "Night light", rows: [
    { type: "custom", comp: "displayNight" },
    { type: "section", text: "Schedule" },
    { type: "select", key: "display.nightSchedule", label: "Schedule", subtext: "Switching it by hand holds until the schedule's next change", options: [
      { value: "off", label: "Off" }, { value: "sun", label: "Sunset to sunrise" }, { value: "custom", label: "Custom times" }
    ] },
    { type: "select", key: "display.nightFrom", when: { key: "display.nightSchedule", value: "custom" }, label: "From", options: halfHours() },
    { type: "select", key: "display.nightTo", when: { key: "display.nightSchedule", value: "custom" }, label: "To", options: halfHours() }
  ] },
  displayShell: { title: "Shell on each screen", rows: [
    { type: "section", text: "Taskbar" },
    { type: "custom", comp: "screens", mode: "bar" },
    { type: "section", text: "Desktop clock, lyrics, widgets and visualiser" },
    { type: "custom", comp: "screens", mode: "desktop" },
    { type: "section", text: "Popups" },
    { type: "custom", comp: "screenSelect", key: "notifs.screen", label: "Notifications", subtext: "Which screens show the notification popups" },
    { type: "custom", comp: "screenSelect", key: "osd.screen", when: { key: "osd.enabled", value: true }, label: "OSD sliders", subtext: "Which screens show the volume and brightness sliders" }
  ] },
  displayText: { title: "Text and cursor", rows: [
    { type: "custom", comp: "displayTextSize" },
    { type: "section", text: "Cursor" },
    // Real cursor theme sizes; a stepper from 0 started at an unusable 4px.
    { type: "select", key: "display.cursorSize", label: "Cursor size", subtext: "Hyprland draws it at this size times each screen's scale, so it matches on every screen; apps started earlier keep the old size until restarted", options: [
      { value: "0", label: "Omarchy's" },
      { value: "16", label: "16 px" },
      { value: "20", label: "20 px" },
      { value: "24", label: "24 px" },
      { value: "32", label: "32 px" },
      { value: "40", label: "40 px" },
      { value: "48", label: "48 px" },
      { value: "64", label: "64 px" }
    ] },
    { type: "select", key: "display.zeroScaling", label: "X11 app scaling", subtext: "Zero scaling keeps X11 apps sharp but small on scaled screens. Needs omacale.lua loaded; lines after it in looknfeel.lua win", options: [
      { value: "auto", label: "Leave as set" },
      { value: "on", label: "Zero scaling (sharp)" },
      { value: "off", label: "Scaled (blurry, right size)" }
    ] }
  ] },
  allApps: { title: "All apps", rows: [ { type: "custom", comp: "allApps" } ] },
  taskbarAppPicker: { title: "Choose apps", rows: [ { type: "custom", comp: "taskbarAppPicker" } ] },
  appInfo: { title: "App info", rows: [ { type: "custom", comp: "appInfo" } ] },
  pluginInfo: { title: "Plugin", rows: [ { type: "custom", comp: "pluginInfo" } ] },
  notifications: {
    title: "Notifications",
    rows: [
      { type: "section", text: "Popups" },
      { type: "custom", comp: "notifs" },
      { type: "nav", icon: "monitor", label: "Screens", subtext: "Which screens show the popups: in Display › Shell on each screen", page: "displayShell" },
      { type: "toggle", key: "notifs.popups.enabled", label: "Show popups", subtext: "Let Omacale draw incoming notifications, even over fullscreen windows. Turn off to use Omarchy’s popups" },
      { type: "toggle", key: "notifs.popups.framed", label: "Attach to frame", subtext: "Grow popups from the corner. Cards float in fullscreen, in Islands mode and when the bar is hidden" },
      { type: "slider", key: "notifs.popups.width", label: "Popup width (at 100% scale)", from: 320, to: 600, step: 10, unit: "px" },
      { type: "section", text: "Toasts" },
      { type: "stepper", key: "utilities.maxToasts", label: "Toasts shown", subtext: "Small toasts over the utilities corner; more wait their turn", from: 1, to: 10, step: 1 },
      { type: "toggle", key: "utilities.toasts.chargingChanged", label: "Charger changes", subtext: "When the charger is plugged in or out" },
      { type: "toggle", key: "utilities.toasts.gameModeChanged", label: "Game mode changes" },
      { type: "toggle", key: "utilities.toasts.dndChanged", label: "Do not disturb changes" },
      { type: "toggle", key: "utilities.toasts.audioOutputChanged", label: "Audio output changes", subtext: "The device sound now plays on" },
      { type: "toggle", key: "utilities.toasts.audioInputChanged", label: "Audio input changes", subtext: "The microphone now in use" },
      { type: "toggle", key: "utilities.toasts.nowPlaying", label: "Now playing", subtext: "The track each time it changes" },
      { type: "section", text: "Notifications" },
      { type: "toggle", key: "notifs.openExpanded", label: "Open expanded", subtext: "Show notification groups and popups expanded by default" },
      { type: "stepper", key: "notifs.groupPreviewNum", label: "Group preview count", subtext: "Notifications shown per group before collapsing", from: 1, to: 10, step: 1 }
    ]
  },
  networkDetail: { title: "Network details", rows: [ { type: "custom", comp: "networkDetail" } ] },
  btPair: { title: "Pair new device", rows: [ { type: "custom", comp: "btPair" } ] },
  btDevice: { title: "Device", rows: [ { type: "custom", comp: "btDevice" } ] },
  appVolumes: { title: "App volumes", rows: [ { type: "custom", comp: "appVolumes" } ] },
  // ---- Panels
  taskbar: {
    title: "Taskbar",
    rows: [
      { type: "section", text: "Behaviour" },
      { type: "select", key: "bar.position", label: "Position", subtext: "Which edge of the screen the bar sits on. Omarchy follows Style \u203a Bar \u203a Position", options: [
        { value: "left", label: "Left" },
        { value: "right", label: "Right" },
        { value: "top", label: "Top" },
        { value: "bottom", label: "Bottom" },
        { value: "omarchy", label: "Omarchy" }
      ] },
      { type: "toggle", key: "bar.persistent", label: "Persistent", subtext: "Keep the bar visible at all times" },
      { type: "toggle", key: "bar.showOnHover", label: "Show on hover", subtext: "Reveal the bar when the cursor reaches its edge" },
      { type: "nav", icon: "monitor", label: "Screens", subtext: "Which screens have a bar, and its edge on each: in Display › Shell on each screen", page: "displayShell" },
      // Everything in the bar, in one list per section: Omacale's items,
      // Omarchy's widgets and plugins alike (pages/LayoutPage.qml). Each row's
      // gear opens its own page below.
      { type: "nav", icon: "apps", label: "Apps", subtext: "Optional dock: pinned apps, groups and folders", page: "taskbarApps", status: "bar.apps.enabled" },
      { type: "section", text: "Bar" },
      { type: "toggle", key: "bar.layout.minimal", label: "Minimal", subtext: "Only the essential icons; the rest, except those pinned below, go behind the chevron" },
      { type: "custom", comp: "barLayout" },
      { type: "section", text: "Scroll actions" },
      { type: "toggle", key: "bar.scroll.workspaces", label: "Workspaces", subtext: "Scroll over the workspace indicator to switch workspaces" },
      { type: "toggle", key: "bar.scroll.volume", label: "Volume", subtext: "Scroll on the top half of the bar to adjust volume" },
      { type: "nav", icon: "brightness_6", label: "Brightness", subtext: "Scrolling on the bottom half, and its step: in Display › Brightness", page: "displayBrightness" }
    ]
  },
  taskbarApps: {
    title: "Taskbar apps",
    rows: [
      { type: "toggle", key: "bar.apps.enabled", label: "Show apps in the taskbar", subtext: "Off by default. A dock inside the bar, on any screen edge" },
      { type: "toggle", key: "bar.apps.showRunning", label: "Show running apps", subtext: "Include unpinned apps. Click to focus or cycle windows; middle-click opens a new instance", when: { key: "bar.apps.enabled", value: true } },
      { type: "toggle", key: "bar.apps.useAvailableSpace", label: "Use available space", subtext: "Grow to fit apps, keeping the clock, tray and other bar controls reachable", when: { key: "bar.apps.enabled", value: true } },
      { type: "stepper", key: "bar.apps.maxShown", label: "Visible slots", subtext: "Maximum length; scroll for more on a crowded bar", from: 1, to: 100, step: 1, when: [{ key: "bar.apps.enabled", value: true }, { key: "bar.apps.useAvailableSpace", value: false }], hide: true },
      { type: "toggle", key: "bar.apps.showSettings", label: "Show settings button", subtext: "Optional shortcut; this page is always available in Taskbar settings", when: { key: "bar.apps.enabled", value: true } },
      { type: "custom", comp: "taskbarApps" }
    ]
  },
  workspaces: {
    title: "Workspaces",
    rows: [
      { type: "stepper", key: "bar.workspaces.shown", label: "Shown", subtext: "Number of workspaces displayed", from: 1, to: 10, step: 1 },
      { type: "select", key: "bar.workspaces.display", label: "Display", subtext: "How each workspace is drawn", options: [
        { value: "shapes", label: "Shapes" },
        { value: "numbers", label: "Numbers" }
      ] },
      { type: "select", key: "bar.workspaces.focusedShape", label: "Focused shape", subtext: "Layout: a circle scrolls, a square tiles, a triangle floats", options: [
        { value: "random", label: "Random" },
        { value: "layout", label: "Layout" }
      ], when: { key: "bar.workspaces.display", value: "shapes" } },
      { type: "select", key: "bar.workspaces.layoutClick", label: "Cycle layout on", subtext: "Of the focused workspace; the other click opens the scratchpad", options: [
        { value: "right", label: "Right click" },
        { value: "left", label: "Left click" },
        { value: "off", label: "Off" }
      ], when: [{ key: "bar.workspaces.display", value: "shapes" }, { key: "bar.workspaces.focusedShape", value: "layout" }] },
      { type: "toggle", key: "bar.workspaces.activeIndicator", label: "Active indicator" },
      { type: "toggle", key: "bar.workspaces.activeTrail", label: "Active trail", subtext: "The indicator's trailing edge lags behind" },
      { type: "toggle", key: "bar.workspaces.occupiedBg", label: "Occupied background", subtext: "Highlight runs of occupied workspaces" },
      { type: "toggle", key: "bar.workspaces.showWindows", label: "Show windows", subtext: "Show icons of open windows on each workspace" },
      { type: "stepper", key: "bar.workspaces.maxWindowIcons", label: "Max window icons", from: 0, to: 10, step: 1 },
      { type: "section", text: "Special workspaces" },
      { type: "select", key: "bar.workspaces.specialDisplay", label: "Display", subtext: "How the scratchpad and other special workspaces are drawn while one is open", options: [
        { value: "icons", label: "Icons" },
        { value: "star", label: "Star only" },
        { value: "letters", label: "Letters" },
        { value: "shapes", label: "Shapes" }
      ] },
      { type: "toggle", key: "bar.workspaces.specialShowWindows", label: "Show windows", subtext: "Show icons of open windows on each special workspace" }
    ]
  },
  overview: {
    title: "Overview",
    rows: [
      { type: "toggle", key: "overview.enabled", label: "Enabled", subtext: "A grid of the workspaces on this monitor, with live window previews. Bind it from Settings \u203a Keybinds" },
      { type: "select", key: "overview.position", label: "Position", subtext: "Float in the middle of the screen, or grow out of the top or bottom edge", options: [
        { value: "top", label: "Top" },
        { value: "middle", label: "Middle" },
        { value: "bottom", label: "Bottom" }
      ] },
      { type: "toggle", key: "overview.detached", label: "Detached", subtext: "At the top or bottom, float a little off the edge like the middle position, instead of growing out of the frame" },
      { type: "slider", key: "overview.gap", when: { key: "overview.detached", value: true }, label: "Detached gap", from: 0, to: 200, step: 4, unit: "px" },
      { type: "section", text: "Grid" },
      { type: "stepper", key: "overview.rows", label: "Rows", from: 1, to: 6, step: 1 },
      { type: "stepper", key: "overview.columns", label: "Columns", from: 1, to: 10, step: 1 },
      { type: "toggle", key: "overview.hideEmptyRows", label: "Hide empty rows", subtext: "Only draw rows that hold a window or the active workspace" },
      { type: "slider", key: "overview.scale", label: "Tile size", from: 0.08, to: 0.3, step: 0.01, unit: "%" },
      { type: "section", text: "Windows" },
      { type: "toggle", key: "overview.previews", label: "Live previews", subtext: "Draw each window's own surface in its tile" },
      { type: "toggle", key: "overview.showIcons", label: "App icons", subtext: "Show the app icon over each window" }
    ]
  },
  activeWindow: {
    title: "Active window",
    rows: [
      { type: "toggle", key: "bar.activeWindow.enabled", label: "Show title", subtext: "Rotated window title in the middle of the bar" },
      { type: "toggle", key: "bar.activeWindow.compact", label: "Compact", subtext: "Show only the last part of titles like 'Page — Browser'" },
      { type: "toggle", key: "bar.popouts.activeWindow", label: "Popout on hover", subtext: "Show a live window preview when hovering" }
    ]
  },
  tray: {
    title: "Tray",
    rows: [
      { type: "toggle", key: "bar.tray.enabled", label: "Show tray" },
      { type: "toggle", key: "bar.tray.background", label: "Background", subtext: "Draw a pill behind the tray" },
      { type: "toggle", key: "bar.tray.recolour", label: "Recolour icons", subtext: "Tint tray icons with the scheme" },
      { type: "toggle", key: "bar.tray.compact", label: "Always compact", subtext: "Keep the tray behind a chevron that hovering opens. Off, it still collapses on its own when the bar runs out of room" },
      { type: "toggle", key: "bar.popouts.tray", label: "Popout on hover", subtext: "Show the tray menu when hovering an icon" },
      { type: "section", text: "Icons" },
      { type: "custom", comp: "trayIcons" }
    ]
  },
  barButtons: {
    title: "Logo, power and focus timer",
    rows: [
      { type: "toggle", key: "bar.logo", label: "Logo", subtext: "Icon at the start of the bar; click opens the launcher" },
      { type: "custom", comp: "logoPicker" },
      { type: "toggle", key: "bar.power", label: "Power button", subtext: "Opens the session menu" },
      { type: "toggle", key: "bar.focusTimer", label: "Focus timer", subtext: "Time left on the focus timer; click starts and pauses it, right-click skips, middle-click opens the Focus tab" }
    ]
  },
  status: {
    title: "Status icons",
    rows: [
      { type: "section", text: "Visible icons" },
      { type: "toggle", key: "bar.status.lockStatus", label: "Caps / num lock", subtext: "Only shown while a lock key is on" },
      { type: "toggle", key: "bar.status.audio", label: "Audio" },
      { type: "toggle", key: "bar.status.microphone", label: "Microphone" },
      { type: "toggle", key: "bar.status.microphoneInUseOnly", label: "Microphone only while recording", subtext: "Hide it until an app opens the microphone" },
      { type: "toggle", key: "bar.status.kbLayout", label: "Keyboard layout", subtext: "Active layout code; hover to switch layouts" },
      { type: "toggle", key: "bar.status.network", label: "Network" },
      { type: "toggle", key: "bar.status.bluetooth", label: "Bluetooth" },
      { type: "toggle", key: "bar.status.bluetoothConnectedOnly", label: "Bluetooth only when connected", subtext: "Hide the idle bluetooth icon" },
      { type: "toggle", key: "bar.status.battery", label: "Battery / power profile" },
      { type: "toggle", key: "bar.status.keepAwake", label: "Keep awake", subtext: "Coffee icon while keep awake is on" },
      { type: "toggle", key: "bar.status.update", label: "Omarchy updates", subtext: "Shown while an Omarchy update is pending; click runs omarchy update" },
      { type: "toggle", key: "bar.status.notifications", label: "Notifications", subtext: "Click opens the sidebar; right click toggles do not disturb" },
      { type: "toggle", key: "bar.status.peripheralBattery", label: "Peripheral batteries", subtext: "Mice, keyboards, headsets and controllers" },
      { type: "custom", comp: "peripheralList", when: { key: "bar.status.peripheralBattery", value: true } },
      { type: "section", text: "Behaviour" },
      { type: "toggle", key: "bar.popouts.statusIcons", label: "Popout on hover", subtext: "Show a details popout when hovering the status icons" }
    ]
  },
  clock: {
    title: "Clock",
    rows: [
      { type: "toggle", key: "bar.clock.enabled", label: "Show clock", subtext: "Turn off to remove the clock (and the time) from the bar entirely" },
      { type: "toggle", key: "bar.clock.background", when: { key: "bar.clock.enabled", value: true }, label: "Background" },
      { type: "toggle", key: "bar.clock.showDate", when: { key: "bar.clock.enabled", value: true }, label: "Show date" },
      { type: "toggle", key: "bar.clock.showMonth", when: [{ key: "bar.clock.enabled", value: true }, { key: "bar.clock.showDate", value: true }], label: "Show month", subtext: "The month after the day, e.g. Thu 17 Dec" },
      { type: "toggle", key: "bar.clock.showIcon", when: { key: "bar.clock.enabled", value: true }, label: "Show icon" },
      { type: "toggle", key: "bar.clock.showSeconds", when: { key: "bar.clock.enabled", value: true }, label: "Show seconds" }
    ]
  },
  // The fork's pages/panels/DashboardPanel.qml.
  dashboard: {
    title: "Dashboard",
    rows: [
      { type: "section", text: "General" },
      { type: "toggle", key: "dashboard.enabled", label: "Enabled" },
      { type: "toggle", key: "dashboard.showOnHover", label: "Show on hover", subtext: "Reveal when the cursor reaches the screen edge" },
      { type: "custom", comp: "shapePicker", key: "dashboard.profileShape", label: "Dashboard profile picture shape" },
      { type: "toggle", key: "dashboard.clockSeconds", label: "Show clock seconds", subtext: "Display seconds for the clock in the main panel" },
      { type: "nav", icon: "timer", label: "Focus tab", subtext: "Study sessions, breaks and subjects", page: "focus" },
      { type: "section", text: "Tabs" },
      { type: "custom", comp: "dashboardTabs", search: [
        { type: "toggle", key: "dashboard.tabs.dashboard", label: "Dashboard" },
        { type: "toggle", key: "dashboard.tabs.media", label: "Media" },
        { type: "toggle", key: "dashboard.tabs.performance", label: "Performance" },
        { type: "toggle", key: "dashboard.tabs.weather", label: "Weather" },
        { type: "toggle", key: "dashboard.tabs.focus", label: "Focus timer", subtext: "The focus timer, study history, countdowns and screen time" },
        { type: "toggle", key: "dashboard.tabs.notes", label: "Notes", subtext: "Notes in Markdown, to-dos and daily habits" }
      ] },
      { type: "section", text: "General" },
      { type: "toggle", key: "dashboard.splash", label: "Hyprland splash", subtext: "Show the current Hyprland splash text" },
      { type: "section", text: "Media" },
      { type: "toggle", key: "dashboard.mediaGif", label: "Media GIF", subtext: "Dance along while media plays" },
      { type: "toggle", key: "dashboard.gifColour", when: { key: "dashboard.mediaShapes", value: false }, label: "Recolor media GIF", subtext: "Apply system theme colors to the media GIF" },
      { type: "toggle", key: "dashboard.mediaShapes", label: "Use material shapes", subtext: "Replace the media GIF with audio-reactive material shapes" },
      { type: "toggle", key: "dashboard.mediaShapeColours", when: { key: "dashboard.mediaShapes", value: true }, label: "Randomize shape colors", subtext: "Randomly shift shape colors while morphing" },
      { type: "toggle", key: "dashboard.mediaVisuals", label: "Replace lyrics with visuals", subtext: "Show the GIF/shapes in the media tab instead of lyrics" },
      { type: "toggle", key: "dashboard.lyrics", label: "Lyrics", subtext: "Synced lyrics (lyrics-api.boidu.dev, LyricsPlus and lrclib.net)" },
      { type: "toggle", key: "dashboard.visualiser", label: "Visualiser", subtext: "Audio bars around the cover art (needs cava)" },
      { type: "section", text: "Performance widgets" },
      { type: "toggle", key: "dashboard.performance.showBattery", label: "Battery" },
      { type: "toggle", key: "dashboard.performance.showGpu", label: "GPU" },
      { type: "toggle", key: "dashboard.performance.showCpu", label: "CPU" },
      { type: "toggle", key: "dashboard.performance.showMemory", label: "Memory" },
      { type: "toggle", key: "dashboard.performance.showStorage", label: "Storage" },
      { type: "toggle", key: "dashboard.performance.showNetwork", label: "Network" }
    ]
  },
  launcher: {
    title: "Launcher",
    rows: [
      { type: "section", text: "General" },
      { type: "toggle", key: "launcher.enabled", label: "Enabled" },
      { type: "text", key: "launcher.actionPrefix", label: "Action prefix", subtext: "Prefix used to run actions in the launcher", placeholder: "Prefix" },
      { type: "text", key: "launcher.menuPrefix", label: "Menu prefix", subtext: "Prefix that opens the Omarchy menu in the launcher", placeholder: "Prefix" },
      { type: "section", text: "Display" },
      { type: "stepper", key: "launcher.maxShown", label: "Max items shown", from: 3, to: 12, step: 1 },
      { type: "stepper", key: "launcher.maxWallpapers", label: "Max wallpapers shown", subtext: "Carousel size for \">wallpaper\" and \">theme\"", from: 1, to: 15, step: 2 },
      { type: "stepper", key: "launcher.dragThreshold", label: "Drag threshold", subtext: "Pixels dragged up from the bottom edge before it opens", from: 10, to: 200, step: 5 },
      { type: "section", text: "Behaviour" },
      { type: "toggle", key: "launcher.vimKeybinds", label: "Vim keybinds", subtext: "Navigate results with Ctrl+J / Ctrl+K" },
      { type: "toggle", key: "launcher.dangerousActions", label: "Enable dangerous actions", subtext: "Allow actions that shut down or log out" },
      { type: "section", text: "Search" },
      { type: "toggle", key: "launcher.fuzzy", label: "Fuzzy search", subtext: "Letters in order are enough (\"ffx\" finds Firefox); exact matches stay first" },
      { type: "text", key: "launcher.fieldPrefix", label: "Field prefix", subtext: "\"@c game\" searches one field: i id, c categories, d comment, e command, w window class, g generic name, k keywords, t terminal apps. Empty turns it off", placeholder: "@" },
      { type: "section", text: "Apps" },
      { type: "toggle", key: "launcher.rankByUse", label: "Rank by use", subtext: "Apps you open often come first among equal matches. The counts stay on this computer" },
      { type: "custom", comp: "launcherUsage", when: { key: "launcher.rankByUse", value: true }, hide: true },
      { type: "toggle", key: "launcher.rowButtons", label: "Row buttons", subtext: "Favourite and hide buttons on every app in the list" },
      { type: "section", text: "Wallpapers" },
      { type: "toggle", key: "launcher.wallpaperTabs", label: "Folder tabs", subtext: "A tab for each folder the wallpapers come from, when there are two or more" }
    ]
  },
  session: {
    title: "Session",
    rows: [
      { type: "toggle", key: "session.enabled", label: "Enabled" },
      { type: "select", key: "session.menu", label: "Menu", subtext: "What the session key opens (Hyprland › Keybinds has the optional Super+Esc and power-key binds)", options: [
        { value: "omacale", label: "Omacale session" },
        { value: "omarchy", label: "Omarchy menu" }
      ] },
      { type: "select", key: "session.style", label: "Style", subtext: "Side drawer or full-screen radial power dial", options: [
        { value: "drawer", label: "Drawer" },
        { value: "dial", label: "Radial dial" }
      ] },
      { type: "toggle", key: "session.dialConfirm", when: { key: "session.style", value: "dial" }, hide: true, label: "Confirm shutdown & reboot", subtext: "Require a second press within 4 seconds" },
      { type: "toggle", key: "session.dialChips", when: { key: "session.style", value: "dial" }, hide: true, label: "Status chips", subtext: "Show Recording active and Keep awake on chips" },
      { type: "select", key: "session.dialTrack", when: { key: "session.style", value: "dial" }, hide: true, label: "Dial track", subtext: "Rim arc with diamond pointer, or halo around the centre emblem", options: [
        { value: "rim", label: "Rim" },
        { value: "halo", label: "Halo" }
      ] },
      { type: "select", key: "session.extraStyle", when: { key: "session.style", value: "drawer" }, hide: true, label: "Lock & screensaver style", subtext: "Lock and Screensaver offer everything Omarchy's System menu does: as two small buttons side by side, or full size like the others", options: [
        { value: "compact", label: "Compact" },
        { value: "full", label: "Full size" }
      ] },
      { type: "custom", comp: "asset", key: "session.gifPath", bundled: "assets/kurukuru.gif", when: { key: "session.gif", value: true }, label: "Picture", subtext: "Shown between the buttons", title: "Select a session picture" },
      { type: "slider", key: "session.gifSpeed", when: { key: "session.gif", value: true }, label: "Animation speed", from: 0.1, to: 2, step: 0.05, unit: "x", commit: "release" },
      { type: "toggle", key: "session.vimKeybinds", when: { key: "session.style", value: "drawer" }, hide: true, label: "Vim keybinds", subtext: "Move between buttons with Ctrl+J / Ctrl+K" },
      { type: "stepper", key: "session.dragThreshold", label: "Drag threshold", subtext: "Pixels dragged in from the right edge before it opens", from: 10, to: 200, step: 5 },
      { type: "select", key: "session.sleepAction", label: "Third button", subtext: "What the download-arrow button does. Falls back to the other one when Omarchy says yours is unavailable, and folds away when neither is", options: [
        { value: "hibernate", label: "Hibernate" },
        { value: "suspend", label: "Suspend" }
      ] },
      { type: "section", text: "Buttons" },
      { type: "custom", comp: "sessionButtons" },
      { type: "section", text: "Icons and commands" },
      { type: "text", key: "session.icons.logout", label: "Logout icon", subtext: "A Material Symbols name", placeholder: "logout" },
      { type: "text", key: "session.icons.shutdown", label: "Shutdown icon", placeholder: "power_settings_new" },
      { type: "text", key: "session.icons.hibernate", label: "Sleep icon", placeholder: "follows the third button" },
      { type: "text", key: "session.icons.reboot", label: "Reboot icon", placeholder: "cached" },
      { type: "text", key: "session.icons.lock", label: "Lock icon", placeholder: "lock" },
      { type: "text", key: "session.icons.screensaver", label: "Screensaver icon", placeholder: "slideshow" },
      { type: "text", key: "session.commands.logout", label: "Logout command", subtext: "Empty runs Omarchy's", placeholder: "omarchy system logout" },
      { type: "text", key: "session.commands.shutdown", label: "Shutdown command", placeholder: "omarchy system shutdown" },
      { type: "text", key: "session.commands.hibernate", label: "Sleep command", subtext: "Set, it always runs as it is", placeholder: "Omarchy's suspend / hibernate" },
      { type: "text", key: "session.commands.reboot", label: "Reboot command", placeholder: "omarchy system reboot" },
      { type: "text", key: "session.commands.lock", label: "Lock command", placeholder: "omarchy-system-lock" },
      { type: "text", key: "session.commands.screensaver", label: "Screensaver command", placeholder: "omarchy-launch-screensaver force" }
    ]
  },
  lock: {
    title: "Lock screen",
    rows: [
      { type: "toggle", key: "lock.enabled", label: "Omacale lock screen", subtext: "Draw Omarchy's lock screen the way Caelestia does; Omarchy keeps the session lock and the password check" },
      { type: "custom", comp: "lock" },
      { type: "section", text: "Cards" },
      { type: "toggle", key: "lock.weather", when: { key: "lock.enabled", value: true }, label: "Weather", subtext: "Conditions, temperature and today's high and low" },
      { type: "toggle", key: "lock.fetch", when: { key: "lock.enabled", value: true }, label: "Fetch", subtext: "Uptime, session and battery beside the logo" },
      { type: "toggle", key: "lock.media", when: { key: "lock.enabled", value: true }, label: "Media", subtext: "What is playing, with skip and pause" },
      { type: "toggle", key: "lock.resources", when: { key: "lock.enabled", value: true }, label: "Resources", subtext: "CPU, memory and disk" },
      { type: "toggle", key: "lock.notifs", when: { key: "lock.enabled", value: true }, label: "Notifications", subtext: "The notification dock, grouped as in the sidebar" },
      { type: "section", text: "Privacy" },
      { type: "toggle", key: "lock.hideNotifs", when: { key: "lock.enabled", value: true }, label: "Hide notification contents", subtext: "Show \"Unlock for notifications\" instead of the notifications themselves" },
      { type: "toggle", key: "lock.sessionControls", when: [{ key: "lock.enabled", value: true }, { key: "lock.resources", value: true }], label: "Session buttons", subtext: "Hover the resources card for logout, shutdown, sleep and reboot. They work without the password" },
      { type: "toggle", key: "lock.revealPassword", when: { key: "lock.enabled", value: true }, label: "Show password button", subtext: "Let the icon in the password field show the characters typed" },
      { type: "section", text: "Screen" },
      { type: "select", key: "lock.blankAfter", when: { key: "lock.enabled", value: true }, label: "Screen off after locking", subtext: "How long the locked screen stays lit when idle before it goes black. Never keeps the panel on until you unlock (burn-in and power draw)", options: [
        { value: "5", label: "5 seconds" },
        { value: "15", label: "15 seconds" },
        { value: "30", label: "30 seconds" },
        { value: "60", label: "1 minute" },
        { value: "300", label: "5 minutes" },
        { value: "0", label: "Never" }
      ] },
      { type: "section", text: "Appearance" },
      { type: "select", key: "lock.profilePicShape", when: { key: "lock.enabled", value: true }, label: "Profile picture shape", subtext: "Choose the shape of the profile picture on the lock screen", options: [
        { value: "circle", label: "Circle" },
        { value: "square", label: "Square" },
        { value: "pill", label: "Pill" },
        { value: "diamond", label: "Diamond" },
        { value: "clamShell", label: "Clam Shell" },
        { value: "pentagon", label: "Pentagon" },
        { value: "gem", label: "Gem" },
        { value: "cookie4", label: "Cookie 4-Sided" },
        { value: "cookie6", label: "Cookie 6-Sided" },
        { value: "cookie7", label: "Cookie 7-Sided" },
        { value: "cookie9", label: "Cookie 9-Sided" },
        { value: "cookie12", label: "Cookie 12-Sided" }
      ] },
      { type: "toggle", key: "lock.useWallpaper", when: { key: "lock.enabled", value: true }, label: "Use the wallpaper", subtext: "Show the wallpaper behind the lock instead of a blurred copy of the screen" },
      { type: "toggle", key: "lock.blur", when: { key: "lock.enabled", value: true }, label: "Blur the wallpaper", subtext: "Blur the wallpaper behind the lock card; the screen copy is always blurred" },
      { type: "toggle", key: "lock.recolourLogo", when: { key: "lock.enabled", value: true }, label: "Recolour the logo", subtext: "Tint the fetch card's logo with the scheme" }
    ]
  },
  // The fork's modules/nexus/pages/panels/NotchPanel.qml.
  notch: {
    title: "Notch",
    rows: [
      { type: "section", text: "General" },
      { type: "toggle", key: "notch.enabled", label: "Enabled", subtext: "Show a dynamic notch pill for media, clock, and focus timer" },
      { type: "section", text: "Standing notch" },
      { type: "toggle", key: "notch.showOnEmptyWorkspace", when: NOTCH_ON, label: "Show on empty workspace", subtext: "Keep the notch visible while no tiled windows are open" },
      { type: "toggle", key: "notch.showWithWindows", when: NOTCH_ON, label: "Show on workspaces with windows", subtext: "Keep the notch visible on workspaces that have windows too" },
      { type: "toggle", key: "notch.alwaysCompact", when: NOTCH_ON, label: "Always compact", subtext: "Always use smaller dimensions even when no windows are open" },
      { type: "toggle", key: "notch.compactWithWindows", when: NOTCH_ON, label: "Compact when windows are open", subtext: "Use smaller dimensions when windows are open to preserve screen space" },
      { type: "toggle", key: "notch.showClock", when: NOTCH_ON, label: "Show clock", subtext: "Show the time and date in the notch" },
      { type: "toggle", key: "notch.showMusic", when: NOTCH_ON, label: "Show music", subtext: "Show the playing track and album art in the notch" },
      { type: "toggle", key: "notch.showFocus", when: NOTCH_ON, label: "Show focus timer", subtext: "Show Pomodoro focus timer countdown and progress ring" },
      { type: "section", text: "Quick controls" },
      { type: "select", key: "notch.expandMode", when: NOTCH_ON, label: "Expand controls", subtext: "How quick controls are revealed from the notch", options: [
        { value: "hover", label: "Hover" },
        { value: "click", label: "Click" },
        { value: "none", label: "Never" }
      ] },
      { type: "toggle", key: "notch.showMediaControls", when: NOTCH_ON, label: "Show media controls", subtext: "Show previous, play/pause, and next track buttons when expanded" },
      { type: "toggle", key: "notch.showFocusControls", when: NOTCH_ON, label: "Show focus timer controls", subtext: "Show pause, skip, and reset buttons when a focus session is active" },
      { type: "section", text: "Behaviour" },
      { type: "stepper", key: "notch.showDuration", when: NOTCH_ON, label: "Show duration", subtext: "How long the transient pill stays up after track or phase change (ms)", from: 1000, to: 10000, step: 500 },
      { type: "section", text: "Content" },
      { type: "toggle", key: "notch.showArtist", when: NOTCH_ON, label: "Show artist", subtext: "Include the artist name alongside the track title" },
      { type: "toggle", key: "notch.artistFirst", when: [NOTCH_ON, { key: "notch.showArtist", value: true }], label: "Artist first", subtext: "\"Artist - Title\" instead of \"Title - Artist\"" },
      { type: "stepper", key: "notch.maxTitleWidth", when: NOTCH_ON, label: "Max title width", subtext: "How wide the title can grow before eliding (px)", from: 100, to: 600, step: 20 },
      { type: "section", text: "Clock" },
      { type: "toggle", key: "notch.showDate", when: NOTCH_CLOCK, label: "Show date", subtext: "Show the date alongside the time in the notch" },
      { type: "toggle", key: "notch.showClockSeconds", when: NOTCH_CLOCK, label: "Show seconds", subtext: "Include seconds in the notch clock display" },
      { type: "select", key: "notch.clockLayout", when: NOTCH_CLOCK, label: "Clock layout", subtext: "Stack date under time or display them side by side", options: [
        { value: "stacked", label: "Stacked" },
        { value: "inline", label: "Inline" }
      ] },
      { type: "select", key: "notch.dateFormat", when: NOTCH_CLOCK, label: "Date format", subtext: "Format used for the date shown in the notch clock", options: [
        { value: "ddd d MMM", label: "Wed 23 Dec" },
        { value: "ddd, MMM d", label: "Wed, Dec 23" },
        { value: "dd/MM", label: "23/12" },
        { value: "MM/dd", label: "12/23" },
        { value: "yyyy-MM-dd", label: "2026-12-23" }
      ] }
    ]
  },
  // The fork's modules/nexus/pages/panels/FocusPanel.qml.
  focus: {
    title: "Focus timer",
    rows: [
      { type: "section", text: "Cycle" },
      { type: "stepper", key: "focus.focusMins", label: "Focus", subtext: "How long a study session is (minutes)", from: 5, to: 180, step: 5 },
      { type: "stepper", key: "focus.shortBreakMins", label: "Short break", subtext: "Minutes", from: 1, to: 60, step: 1 },
      { type: "stepper", key: "focus.longBreakMins", label: "Long break", subtext: "Minutes", from: 5, to: 180, step: 5 },
      { type: "stepper", key: "focus.cyclesBeforeLongBreak", label: "Sessions before a long break", from: 2, to: 8, step: 1 },
      { type: "toggle", key: "focus.autoPlay", label: "Start the next phase by itself", subtext: "Breaks and sessions follow each other without a press" },
      { type: "section", text: "Goals" },
      { type: "stepper", key: "focus.streakThresholdMins", label: "Day counts for the streak after", subtext: "Minutes studied", from: 5, to: 480, step: 5 },
      { type: "stepper", key: "focus.dailyGoalMins", label: "Daily goal", subtext: "Minutes studied", from: 15, to: 960, step: 15 },
      { type: "section", text: "Subjects" },
      { type: "text", key: "focus.subjects", label: "Subjects", subtext: "Separated by commas; study time is kept for each", placeholder: "Maths, Physics" },
      { type: "section", text: "Sound and notifications" },
      { type: "toggle", key: "focus.chime", label: "Chime", subtext: "A sound when a session or break ends" },
      { type: "toggle", key: "focus.autoDnd", label: "Do not disturb while focusing", subtext: "Turned on with a session and off again after it" },
      { type: "section", text: "Where to find it" },
      { type: "toggle", key: "dashboard.tabs.focus", label: "Dashboard tab", subtext: "The timer, study history, countdowns and screen time" },
      { type: "toggle", key: "focus.screenTime", when: { key: "dashboard.tabs.focus", value: true }, label: "Screen time", subtext: "Keep how long each app is used, for 30 days, on this computer only" },
      { type: "toggle", key: "utilities.toggles.focus", label: "Quick toggle", subtext: "Start and pause it from the utilities drawer" },
      { type: "nav", icon: "toolbar", label: "Notch", subtext: "Shows the running timer and its buttons", page: "notch" }
    ]
  },
  // Caelestia osdconfig.hpp.
  osd: {
    title: "OSD",
    rows: [
      { type: "toggle", key: "osd.enabled", label: "Omacale OSD", subtext: "Caelestia's sliders out of the edge of the frame, and toasts for every other Omarchy OSD" },
      { type: "custom", comp: "osd" },
      { type: "nav", icon: "monitor", label: "Screens", subtext: "Which screens show the sliders: in Display › Shell on each screen", page: "displayShell" },
      { type: "section", text: "Sliders" },
      { type: "toggle", key: "osd.enableBrightness", when: { key: "osd.enabled", value: true }, label: "Brightness", subtext: "Shown once Omarchy has reported the display's level" },
      { type: "toggle", key: "osd.enableMicrophone", when: { key: "osd.enabled", value: true }, label: "Microphone", subtext: "The input volume, and show the OSD when it changes" },
      { type: "stepper", key: "osd.hideDelay", when: { key: "osd.enabled", value: true }, label: "Hide after", subtext: "How long it stays out after a change (ms)", from: 500, to: 10000, step: 250 },
      { type: "section", text: "Toasts" },
      { type: "toggle", key: "osd.toasts", when: { key: "osd.enabled", value: true }, label: "Other OSD messages", subtext: "Media, microphone, keyboard backlight, input devices, power and the rest as toasts; off, Omarchy draws them" }
    ]
  },
  sidebar: {
    title: "Sidebar",
    rows: [
      { type: "section", text: "General" },
      { type: "toggle", key: "sidebar.enabled", label: "Enabled", subtext: "Enable notification sidebar drawer" },
      { type: "select", key: "sidebar.position", label: "Side", subtext: "Where the sidebar, utilities, session menu, toasts and OSD sit", options: [
        { value: "auto", label: "Automatic (away from the bar)" },
        { value: "left", label: "Left" },
        { value: "right", label: "Right" }
      ] },
      { type: "slider", key: "sidebar.width", label: "Sidebar width (at 100% scale)", from: 320, to: 600, step: 10, unit: "px" }
    ]
  },
  // The fork's pages/panels/UtilitiesPanel.qml.
  utilities: {
    title: "Utilities",
    rows: [
      { type: "section", text: "General" },
      { type: "toggle", key: "utilities.enabled", label: "Enabled", subtext: "Show the utilities panel" },
      { type: "section", text: "Cards" },
      { type: "toggle", key: "utilities.cards.keepAwake", when: UTIL_ON, label: "Keep awake", subtext: "Show the idle inhibitor card" },
      { type: "toggle", key: "utilities.cards.recorder", when: UTIL_ON, label: "Screen recorder", subtext: "Show the screen recorder card" },
      { type: "toggle", key: "utilities.cards.quickToggles", when: UTIL_ON, label: "Quick toggles", subtext: "Show the quick toggles card" },
      { type: "section", text: "Quick toggles" },
      { type: "custom", comp: "quickToggleList", when: UTIL_ON, search: [
        { type: "toggle", key: "utilities.toggles.wifi", label: "Wi-Fi" },
        { type: "toggle", key: "utilities.toggles.bluetooth", label: "Bluetooth" },
        { type: "toggle", key: "utilities.toggles.mic", label: "Microphone" },
        { type: "toggle", key: "utilities.toggles.settings", label: "Settings", subtext: "Opens Omacale settings" },
        { type: "toggle", key: "utilities.toggles.gameMode", label: "Game mode" },
        { type: "toggle", key: "utilities.toggles.dnd", label: "Do not disturb" },
        { type: "toggle", key: "utilities.toggles.nightlight", label: "Night light" },
        { type: "toggle", key: "utilities.toggles.focus", label: "Focus timer" }
      ] },
      { type: "section", text: "Size" },
      { type: "slider", key: "utilities.width", label: "Utilities width (at 100% scale)", from: 320, to: 600, step: 10, unit: "px" }
    ]
  }
}

// Where each sub-page hangs, so opening one by its id (IPC, a popout's
// button) opens the page it belongs to with a way back.
// Sub-pages opened from a custom page or linked from several pages fall
// back to `linksTo` only if missing here.
var PARENTS = {
  wallpapers: "style", colours: "style", themes: "colours",
  deskClock: "background", deskLyrics: "background", visualiser: "background", deskWidgets: "background",
  frame: "tokens", glass: "tokens", liquid: "tokens",
  networkDetail: "network", btPair: "bluetooth", btDevice: "bluetooth", appVolumes: "audio",
  displayProfiles: "display", displayWorkspaces: "display", displayBrightness: "display", displayNight: "display", displayShell: "display", displayText: "display",
  pluginInfo: "plugins", allApps: "apps", appInfo: "allApps",
  dashboard: "panels", taskbar: "panels", launcher: "panels", sidebar: "panels", utilities: "panels", notch: "panels", osd: "panels",
  session: "panels", lock: "panels", overview: "panels", focus: "panels",
  taskbarApps: "taskbar", taskbarAppPicker: "taskbarApps", workspaces: "taskbar", activeWindow: "taskbar", tray: "taskbar", barButtons: "taskbar", status: "taskbar", clock: "taskbar",
  keybinds: "hyprland", looknfeel: "hyprland",
  notifications: "services"
}
// Ids that were pages of their own, which binds and scripts may still name.
var MOVED = { desktop: "background" }

function pathTo(id) {
  var at = MOVED[id] || id, stack = []
  while (PARENTS[at]) { stack.unshift(at); at = PARENTS[at] }
  return { page: at, stack: stack }
}

function pageById(id) {
  for (var i = 0; i < pages.length; i++) if (pages[i].id === id) return pages[i]
  return subpages[id] ? { id: id, label: subpages[id].title, rows: subpages[id].rows, isSub: true } : null
}

function linksTo(rows, id) {
  for (var i = 0; i < rows.length; i++) if (rows[i].type === "nav" && rows[i].page === id) return true
  return false
}

function parentOf(id) {
  if (!subpages[id]) return ""
  if (PARENTS[id]) return PARENTS[id]
  for (var i = 0; i < pages.length; i++) if (linksTo(pages[i].rows, id)) return pages[i].id
  for (var s in subpages) if (s !== id && linksTo(subpages[s].rows, id)) return s
  return ""
}

// The pages leading to a page, from its top-level page: ["panels", "taskbar",
// "workspaces"], what Settings.openAt takes.
function chain(id) {
  var out = [], seen = {}
  while (id && !seen[id] && pageById(id)) {
    seen[id] = true
    out.unshift(id)
    id = parentOf(id)
  }
  return out
}

// Where a page is, by name: ["Panels", "Taskbar", "Workspaces"].
function crumbs(id) {
  return pageLabels(chain(id))
}

function pageLabels(ids) {
  return ids.map(function(c) { return pageById(c).label })
}

// A page's sub-pages, in the order its nav rows list them, then the rest.
function childrenOf(id) {
  var out = [], p = pageById(id)
  if (p) for (var i = 0; i < p.rows.length; i++) {
    var r = p.rows[i]
    if (r.type === "nav" && parentOf(r.page) === id && out.indexOf(r.page) < 0) out.push(r.page)
  }
  for (var s in subpages) if (parentOf(s) === id && out.indexOf(s) < 0) out.push(s)
  return out
}

// Static for the lifetime of this module. Keep row and breadcrumb identities
// stable so ScriptModel can retain the controls shared by successive queries.
var searchIndex = null
function buildSearchIndex() {
  var out = [], done = {}
  var visit = function(id) {
    if (done[id]) return
    done[id] = true
    var p = pageById(id)
    if (!p) return
    var ids = chain(id), path = pageLabels(ids)
    var section = "", header = null
    var scan = function(rows) {
      for (var i = 0; i < rows.length; i++) {
        var r = rows[i]
        if (r.type === "section") { section = r.text; header = null; continue }
        if (r.type === "custom" && r.search) { scan(r.search); continue }
        if (r.type === "custom" || r.type === "nav") continue
        if (!header) {
          var sec = section && section !== p.label ? section : ""
          var head = path.concat(sec ? [sec] : []).join(" › ")
          // `trail`: each part and the pages to open for it (RowCrumb).
          var trail = path.map(function(label, n) { return { label: label, pages: ids.slice(0, n + 1) } })
          if (sec) trail.push({ label: sec, pages: ids, section: sec })
          header = { type: "section", text: head, trail: trail }
        }
        out.push({ row: r, header: header, text: (r.label + " " + (r.subtext || "") + " " + p.label).toLowerCase() })
      }
    }
    scan(p.rows)
    var kids = childrenOf(id)
    for (var k = 0; k < kids.length; k++) visit(kids[k])
  }
  for (var t = 0; t < pages.length; t++) visit(pages[t].id)
  for (var id in subpages) visit(id)
  return out
}

// Only the matching rows depend on the query and live visibility settings.
// Without a config reader the caller gets all matches, including hidden ones.
function searchRows(query, get) {
  var q = String(query || "").trim().toLowerCase()
  if (!q) return []
  if (!searchIndex) searchIndex = buildSearchIndex()
  var out = [], shown = null
  for (var i = 0; i < searchIndex.length; i++) {
    var entry = searchIndex[i]
    if (entry.text.indexOf(q) < 0) continue
    if (get && entry.row.hide && !whenHolds(entry.row.when, get)) continue
    if (!shown || entry.header.text !== shown.text) {
      shown = entry.header
      out.push(shown)
    }
    out.push(entry.row)
  }
  return out
}
