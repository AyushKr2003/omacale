.pragma library

// Every Omacale setting and its default. Config.qml builds its JSON adapter
// from these values, and "reset" writes them back.
var values = {
  appearance: {
    palette: "material",     // material (M3 scheme from the seed) | omarchy (the theme's own colours)
    mode: "auto",            // auto | dark | light
    variant: "tonalspot",    // M3 dynamic scheme
    seed: "",                // "" = Omarchy theme accent, else "#rrggbb"
    seedTheme: "",           // the Omarchy theme a custom seed was picked under
    seedFollowsTheme: true,  // a theme switch drops a seed picked under another theme
    seedFromWallpaper: false, // the wallpaper's colour as the seed; `seed` is kept for when this is off
    omarchySurfaces: false,  // Material colours on Omarchy's own menus too (a block in ~/.config/omarchy/shell.toml)
    pureBlack: false,        // dark only: panels and drawers pure #000 (cards a hair lighter), to match a black-bezel monitor
    tunes: {},               // theme name -> ColourTune.js tune (Omarchy palette only)
    animScale: 1.0,
    // Caelestia appearance.deformScale: how much drawers stretch as they
    // move (0 turns the jelly off).
    deformScale: 1.0,
    // Omacale: Settings › Motion › Scroll speed, Omacale's own scroll views
    // only (components/containers/WheelSpeed.qml). 1 = Qt's own scrolling.
    scrollSpeed: 1.0,
    // UI scale. `source` omarchy follows ~/.config/omarchy/shell.toml ([font]
    // base-size, [spacing] scale); custom uses `ui`. font/padding/spacing/rounding
    // are Caelestia's appearance.*.scale, applied on top.
    scale: { source: "omarchy", ui: 1.0, font: 1.0, padding: 1.0, spacing: 1.0, rounding: 1.0 },
    shadow: true,
    // The fork's islands: no frame, the bar, notch and drawers float as
    // rounded islands. Mode: unified | sections | widgets; sizes in px.
    islands: false, islandMode: "sections", islandGap: 8, islandBarPadding: 4, islandWidgetGap: 6,
    transparency: { enabled: false, base: 0.85, layers: 0.4, tuneBlur: true, blurSize: 8, blurPasses: 2, blurBrightness: 0.8172 }
  },
  border: { thickness: 10, rounding: 25, smoothing: 20 },
  bar: {
    position: "left",
    excludedScreens: [], screenPositions: [],   // per screen (core/Screens.js)
    persistent: true,
    showOnHover: true,
    innerWidth: 40,        // the pills' breadth (px at 1x)
    logo: true,
    logoIcon: "omarchy",   // see Logos.js
    power: true, focusTimer: false,
    workspaces: { shown: 5, display: "shapes", focusedShape: "random", layoutClick: "right", activeIndicator: true, activeTrail: true, occupiedBg: false, showWindows: true, maxWindowIcons: 5, specialDisplay: "icons", specialShowWindows: true },
    activeWindow: { enabled: true, compact: false },
    apps: { enabled: false, showRunning: true, useAvailableSpace: true, showSettings: false, maxShown: 8, items: [] },
    tray: { enabled: true, background: false, recolour: false, compact: false, hiddenIcons: [] },
    plugins: { enabled: true, compact: false, unpinned: [], hidden: [] },
    // Settings › Taskbar › Layout. Empty lists mean the default order (BarLayout.js).
    layout: { start: [], center: [], end: [], removed: [], drawer: [], hidden: [], maxShown: 0, minimal: false, favourites: [], seen: [], adopted: false, fresh: [], showDuplicates: false, chevronOnHover: false },
    clock: { enabled: true, showIcon: true, showDate: false, showMonth: false, showSeconds: false, background: false },
    status: { lockStatus: true, audio: false, microphone: false, network: true, bluetooth: true, battery: true, keepAwake: true, update: true, notifications: true, bluetoothConnectedOnly: false, microphoneInUseOnly: false, kbLayout: false, peripheralBattery: false },
    // Devices left out of the peripheral battery icon and popout, by model or UPower path.
    peripheralBatteryExcluded: [],
    popouts: { statusIcons: true, tray: true, activeWindow: true },
    scroll: { workspaces: true, volume: true, brightness: true }
  },
  dashboard: {
    enabled: true, showOnHover: true, clockSeconds: false, mediaGif: true, mediaGifPath: "", lyrics: true, visualiser: true,
    tabs: { dashboard: true, media: true, performance: true, weather: true, notes: false, focus: false },
    tabOrder: ["dashboard", "media", "performance", "weather", "focus", "notes"],
    removedTabs: [],            // off Settings' list of tabs, and off the dashboard
    profileShape: "pill",       // the profile picture's outline, an MShape name
    splash: false,              // Hyprland's splash line in the user card's bubble
    gifColour: false,           // tint the bongo cat in the theme's primary
    mediaShapes: false,         // a shape that morphs with the music in the cat's place
    mediaShapeColours: true,    // ... in a new theme colour each time
    mediaVisuals: false,        // the cat (or the shape) in the Media tab in place of the lyrics
    performance: { showCpu: true, showGpu: true, showMemory: true, showStorage: true, showNetwork: true, showBattery: true }
  },
  launcher: { enabled: true, maxShown: 7, maxWallpapers: 9, actionPrefix: ">", menuPrefix: ":", vimKeybinds: false, dangerousActions: true, dragThreshold: 50, wallpaperPicker: "omacale", themePicker: "omacale", favouriteApps: [], hiddenApps: [],
    fuzzy: false,           // letters in order are enough to match ("ffx" finds Firefox)
    rankByUse: false,       // apps opened often come first; the counts stay on this computer
    rowButtons: false,      // favourite and hide buttons on app rows
    fieldPrefix: "@",       // searches one field: "@c game" looks in categories
    wallpaperTabs: false    // a tab per folder under the wallpaper carousel
  },
  session: {
    enabled: true, gif: true, vimKeybinds: false, dragThreshold: 30, sleepAction: "hibernate",
    menu: "omacale",        // what the session IPC opens: "omacale" (the drawer) or "omarchy" (its System menu)
    style: "drawer",        // "drawer" (the side drawer) | "dial" (the fork's full-screen radial power hub)
    dialConfirm: true,      // shutdown and reboot need a second press in the dial
    dialChips: true,        // show recording / keep-awake chips in the dial
    dialTrack: "rim",       // "rim" (wavy track + diamond bead) | "halo" (wavy ring round the emblem)
    gifSpeed: 0.7, gifPath: "", extraButtons: true,
    // Settings › Session › Buttons: Lock and Screensaver "compact" (half-size,
    // side by side) or "full"; the drawer's items top to bottom; the ones left out.
    extraStyle: "compact",
    order: ["logout", "shutdown", "gif", "hibernate", "reboot", "lock", "screensaver"],
    hidden: [],
    // Caelestia session.icons / session.commands; "" = Omarchy's (or the built-in) default.
    icons: { logout: "", shutdown: "", hibernate: "", reboot: "", lock: "", screensaver: "" },
    commands: { logout: "", shutdown: "", hibernate: "", reboot: "", lock: "", screensaver: "" }
  },
  sidebar: { enabled: true, position: "auto", width: 430 },
  // Workspace overview (SUPER + TAB). `scale` is a ceiling: the grid is shrunk
  // further whenever rows x columns would not fit the screen.
  overview: { enabled: true, position: "middle", detached: false, gap: 48, rows: 2, columns: 5, scale: 0.18, hideEmptyRows: true, previews: true, showIcons: true },
  // Off until the user turns it on: switching it on hands Omarchy's lock
  // plugin over to Omacale (scripts/lock-screen), and switching
  // it off gives Omarchy's own lock view straight back.
  lock: {
    enabled: false,
    weather: true, fetch: true, media: true, resources: true, notifs: true,
    // Private by default: notification contents hidden, the wallpaper (not a
    // copy of the screen) behind the card, and no "show password" button.
    hideNotifs: true, recolourLogo: true, blur: true, useWallpaper: true, revealPassword: false,
    profilePicShape: "clamShell", // the profile picture's outline, an MShape name
    // Caelestia lock.enableSessionControls: hovering the resources card swaps
    // it for logout, shutdown, sleep and reboot, which work without the
    // password, so off by default as upstream.
    sessionControls: false,
    // Seconds after the lock before the screen goes black; 0 never blanks it.
    // Read live by the patched lock service (scripts/lock-screen).
    blankAfter: 5,
    // Set when the watchdog gave the lock back to Omarchy after an update
    // broke it (services/Handover.qml), with the Omacale version it broke
    // under; reinstalling from Settings clears it, and a newer Omacale
    // tries once more by itself.
    autoFellBack: false, fellBackVersion: ""
  },
  utilities: {
    enabled: true, width: 430,
    // Caelestia utilities.maxToasts and utilities.toasts (utilitiesconfig.hpp),
    // for the toasts Omacale raises (services/Toaster.qml).
    maxToasts: 4,
    toasts: { chargingChanged: true, gameModeChanged: true, dndChanged: true, audioOutputChanged: true, audioInputChanged: true, nowPlaying: false },
    // Caelestia's default quick toggles (utilitiesconfig.hpp), plus Omarchy's
    // night light, off by default so the card keeps Caelestia's single row.
    toggles: { wifi: true, bluetooth: true, mic: true, settings: true, gameMode: true, dnd: true, nightlight: false, focus: false },
    toggleOrder: [], removedToggles: [],
    cards: { keepAwake: true, recorder: true, quickToggles: true }
  },
  // The fork's notch (caelestia_fork_vacuited notchconfig.hpp), its defaults.
  notch: {
    enabled: true, showDuration: 4000, maxTitleWidth: 260, showArtist: true, artistFirst: true,
    showOnEmptyWorkspace: true, showWithWindows: true, alwaysCompact: false, compactWithWindows: true,
    showClock: false, showMusic: true,
    showDate: true, showClockSeconds: false, clockLayout: "stacked", dateFormat: "ddd d MMM",
    expandMode: "hover",     // hover | click | none
    showMediaControls: true,
    showFocus: true, showFocusControls: true
  },
  // The fork's focus timer (focusconfig.hpp); subjects are "a, b, c" here.
  focus: {
    focusMins: 25, shortBreakMins: 5, longBreakMins: 15, cyclesBeforeLongBreak: 4,
    autoPlay: true, autoDnd: true, chime: true, streakThresholdMins: 30, dailyGoalMins: 240, subjects: "", screenTime: true
  },
  // Caelestia osdconfig.hpp. Volume and brightness keys only reach it once
  // Omarchy's own OSD has stepped aside for them (scripts/osd-handover);
  // toasts (Omacale's): every other Omarchy OSD as a utilities toast;
  // autoFellBack: as lock's.
  osd: { enabled: true, hideDelay: 2000, enableBrightness: true, enableMicrophone: false, toasts: true, screen: "all", autoFellBack: false, fellBackVersion: "" },
  // Caelestia backgroundconfig.hpp (the wallpaper itself stays Omarchy's).
  // Settings › Display › Cursor: 0 / "auto" leave Omarchy's (or the user's) own.
  display: { cursorSize: 0, zeroScaling: "auto", linkBrightness: false, quickOnConnect: false, nightTemp: 4000, nightSchedule: "off", nightFrom: "20:00", nightTo: "07:00" },
  background: {
    excludedScreens: [],
    desktopClock: {
      enabled: false, scale: 1.0, position: "bottom-right", x: -1, y: -1, style: "classic", surfaceStyle: "glass", invertColors: false,
      background: { enabled: false, opacity: 0.7, blur: true },
      shadow: { enabled: true, opacity: 0.7, blur: 0.4 },
      // Per-style options under the fork's names (clocks/*, DesktopClockPage.qml).
      options: {
        showSeconds: false,
        showDate: true,
        colorRole: "",
        shape: "Cookie9Sided",
        constantlyRotate: false,
        timeIndicators: true,
        hourHandStyle: "classic",
        minuteHandStyle: "classic",
        secondHandStyle: "line",
        dialNumberStyle: "full",
        dateStyle: "bubble",
        orientation: "vertical",
        font: "gsans",
        boldColor: "inverseSurface",
        softColor: "primary",
        alignment: "left",
        weight: "medium",
        labelFontWeight: "light",
        timeColor: "",
        labelColor: "onSurface",
        fontSize: 84,
        labelFontSize: 42,
        showDateAndWeather: true
      }
    },
    // The fork's backgroundconfig.hpp DesktopLyrics (no frosted surface/blur plate).
    desktopLyrics: {
      enabled: false, overlay: false, autoHideFullscreen: true, autoHideTiled: true,
      scale: 1.0, position: "bottom-center", style: "apple", x: -1, y: -1,
      width: 480, alignment: 1, surfaceStyle: "glass", invertColors: false,
      background: { enabled: false, opacity: 0.7 },
      shadow: { enabled: true, opacity: 0.7, blur: 0.4 },
      options: {
        lineCount: 0,
        fontWeight: "bold",
        wordLift: true,
        depthBlur: true,
        showInstrumentalDots: true,
        showBackingVocals: true,
        duetOppositeAlign: true,
        secondaryTextMode: "auto",
        lineSyncedSweep: false,
        fadeEdges: true,
        fontFamily: "body",
        verticalAnchor: "center",
        activeColor: "auto",
        unsungColor: "auto",
        inactiveColor: "auto"
      }
    },
    // The fork's backgroundconfig.hpp DesktopWidgets. An entry: { id, type,
    // enabled, x, y (-1: placed by itself), style, sizeMode, options }.
    desktopWidgets: {
      enabled: false, position: "top-right", columns: 2, hideWithWindows: true,
      surfaceStyle: "glass", opacity: 0.7, blur: true, scale: 1.0,
      entries: [{ id: "weather", enabled: true }, { id: "pomodoro", enabled: true }, { id: "calendar", enabled: true }]
    },
    visualiser: {
      enabled: false, autoHide: true, blur: false, rounding: 1, spacing: 1,
      style: "aurora", position: "bottom", layout: "split", mirrored: false, heightScale: 0.4, opacity: 0.75, centerGap: 0.2, gradientMode: "tritone", primaryColorRole: "primary",
      secondaryColorRole: "inversePrimary", accentColorRole: "tertiary", glow: 0.35, sensitivity: 1, attackMs: 45, decayMs: 220, beatReactivity: 0.5, monstercat: true, idleMode: "ambient", idleTimeout: 3,
      options: { peakCaps: true, auroraLayers: 3, auroraSpeed: 0.85, auroraShimmer: 0.65, waveLayers: 2, waveFill: 0.45, waveCrest: 2.5, dotSize: 1, dotTrails: true, glowSpread: 0.8, glowAllEdges: false }
    }
  },
  // The look for Omarchy updates (UpdateService), hours apart.
  updates: { auto: true, interval: 6 },
  general: { clock24: true, weatherLocation: "", units: "metric",
    settingsWindow: false   // Settings as a window of its own, not a drawer
  },
  // popups.enabled only takes effect once the notification daemon has handed
  // its own toasts over (scripts/notif-popups). autoFellBack: as lock's.
  notifs: { screen: "all", groupPreviewNum: 3, openExpanded: false, popups: { enabled: true, framed: true, width: 430 }, autoFellBack: false, fellBackVersion: "" },
  // Caelestia services / dashboard polling. Steps are Omarchy's 5%, not
  // Caelestia's 10%, so the bar scrolls like Omarchy's volume keys.
  services: { mediaUpdateInterval: 500, resourceUpdateInterval: 1000, volumeStep: 5, brightnessStep: 5, visualiserBars: 60, lyricsBackend: "lrclib" },
  // Liquid motion (Settings › Motion): springs, necks and drops on
  // top of Caelestia's drawers. Off, Omacale moves exactly as
  // Caelestia does. `preset` other than "custom" overrides the numbers below
  // (core/LiquidMath.js PRESETS); "custom" uses them.
  liquid: {
    enabled: false,
    preset: "balanced",      // subtle | balanced | bouncy | custom
    style: "slide",          // slide (Caelestia's path) | drop (grow out of a narrow drop)
    drawers: { dashboard: true, launcher: true, session: true, utilities: true, sidebar: true, popouts: true, osd: true, settings: true, overview: true },
    stiffness: 170, damping: 18,
    bulge: 0.6,
    neck: true, neckWidth: 20,
    narrow: 0.07, rounding: true,
    sag: 220, wobble: 260,
    detach: { neckBreak: true, ripples: true, stray: true }
  },
  // Morph motion (Settings › Motion › Style, core/Morph.qml): drawers come
  // and go, and popouts morph into each other, as Serpantinum's panels do.
  // Never on with liquid motion.
  morph: { enabled: false },
  // Layer presets (Settings › Presets, core/Preset.qml). Picking a preset
  // writes only `active`; the user's own colours and settings stay untouched.
  preset: {
    active: "default",       // default | winter
    snow: true,
    snowAmount: 0.5,
    snowOnBattery: false,
    barSnow: true
  },
  // Glass (Settings › Glass): Vitreus's glass on the frame and drawers --
  // translucent over Hyprland's blur, smoked or milky, lit on the edge.
  // Off, they are drawn as Caelestia's (or with Transparency, as that).
  glass: {
    enabled: false,
    opacity: 0.36,           // how much of the body covers what is behind (pleamar's glass: 36%)
    tone: "milk",            // milk (Frosted: lifted towards white, Vitreus's look) | clear | smoke
    toneAmount: 0.35,
    light: 1.0,              // edge light
    pointer: true,           // the light follows the pointer
    tuneBlur: true,          // Hyprland's blur set for glass while it is on (services/GlassBlur.qml)
    frost: 5,                // that blur's size
    bevel: 18,               // how wide the glass's rounded edge is (px)
    lens: true,              // the bevel bends what is behind (modules/drawers/GlassBackdrop.qml)
    lensFrost: 0.3,          // the lens's own frost (0 is clear glass; 0.3 is Serpantinum's light soften)
    dome: 0.35,              // what is behind, a little magnified towards a drawer's middle
    refraction: 1.0,         // how thick the glass is: how much it bends
    dispersion: 0.35,        // colour fringes where it bends hard
    motion: true,            // a moving drawer or card bends harder for a moment (Serpantinum's)
    nested: true             // the cards are glass of their own over the drawer's (components/GlassCard.qml)
  }
}

function get(obj, key) {
  var parts = key.split(".")
  for (var i = 0; i < parts.length; i++) {
    if (obj === undefined || obj === null) return undefined
    obj = obj[parts[i]]
  }
  return obj
}

// Every setting under `prefix` ("" for all), its groups opened up.
function keysUnder(prefix) {
  var out = []
  function walk(defs, at) {
    for (var k in defs) {
      var key = at ? at + "." + k : k
      if (defs[k] && typeof defs[k] === "object" && !Array.isArray(defs[k]) && Object.keys(defs[k]).length > 0) walk(defs[k], key)
      else out.push(key)
    }
  }
  walk(prefix ? get(values, prefix) : values, prefix)
  return out
}
