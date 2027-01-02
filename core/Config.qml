pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Defaults.js" as D
import ".."

// Omacale settings, persisted to ~/.config/omacale/settings.json.
// The file only exists once something is changed; edits made by hand are
// picked up live. Read values with Config.o.<section>.<key>.
QtObject {
  id: root

  readonly property string dir: Quickshell.env("HOME") + "/.config/omacale"
  readonly property string path: dir + "/settings.json"
  readonly property var o: file.adapter
  property bool loaded: false
  property real lastLoad: 0

  function get(key) {
    const parts = key.split(".")
    let obj = o
    for (let i = 0; i < parts.length && obj; i++) obj = obj[parts[i]]
    return obj
  }
  function set(key, value) {
    const parts = key.split(".")
    let obj = o
    for (let i = 0; i < parts.length - 1; i++) obj = obj[parts[i]]
    if (obj[parts[parts.length - 1]] !== value) {
      obj[parts[parts.length - 1]] = value
      // A set() is never the file being read back, so it is always saved --
      // even in the 300ms after a load that onAdapterUpdated ignores, which
      // is when a handover installed at startup clears its fallback mark.
      if (loaded)
        saveTimer.restart()
    }
  }
  function defaultOf(key) {
    const v = D.get(D.values, key)
    return v && typeof v === "object" ? JSON.parse(JSON.stringify(v)) : v
  }
  // By value: the adapter hands lists back as its own sequences; plain objects
  // (like appearance.tunes) compare by JSON instead of Array.from([]).
  function same(a, b) {
    if (a === b) return true
    if (!a || !b || typeof a !== "object" || typeof b !== "object") return false
    if (Array.isArray(b) || (typeof a.length === "number" && typeof b.length === "number"))
      return JSON.stringify(Array.from(a)) === JSON.stringify(Array.from(b))
    return JSON.stringify(a) === JSON.stringify(b)
  }
  function isDefault(key) { return same(get(key), defaultOf(key)) }
  function reset(key) { set(key, defaultOf(key)) }
  function keysUnder(prefix) { return D.keysUnder(prefix) }

  // Put every key back to its default.
  function resetAll() {
    for (const k of D.keysUnder("")) reset(k)
  }

  // Coalesce bursts of changes (sliders) into one write.
  property Timer saveTimer: Timer {
    interval: 250
    onTriggered: root.mkdir.running = true
  }
  property Process mkdir: Process {
    command: ["mkdir", "-p", root.dir]
    onExited: root.file.writeAdapter()
  }

  property FileView file: FileView {
    path: root.path
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { root.loaded = true; root.lastLoad = Date.now() }
    onLoadFailed: root.loaded = true
    // Changes that come from reading the file itself must not be written back.
    onAdapterUpdated: if (root.loaded && Date.now() - root.lastLoad > 300) root.saveTimer.restart()

    JsonAdapter {
      property JsonObject appearance: JsonObject {
        property string palette: "material"
        property string mode: "auto"
        property string variant: "tonalspot"
        property string seed: ""
        property string seedTheme: ""
        property bool seedFollowsTheme: true
        property bool seedFromWallpaper: false
        property bool omarchySurfaces: false
        property bool pureBlack: false
        // Theme name -> normalised ColourTune.js tune (replaced whole).
        property var tunes: ({})
        property real animScale: 1.0
        property real deformScale: 1.0
        property real scrollSpeed: 1.0
        property JsonObject scale: JsonObject {
          property string source: "omarchy"
          property real ui: 1.0
          property real font: 1.0
          property real padding: 1.0
          property real spacing: 1.0
          property real rounding: 1.0
        }
        property bool shadow: true
        property bool islands: false
        property string islandMode: "sections"
        property int islandGap: 8
        property int islandBarPadding: 4
        property int islandWidgetGap: 6
        property JsonObject transparency: JsonObject {
          property bool enabled: false
          property real base: 0.85
          property real layers: 0.4
          property bool tuneBlur: true
          property int blurSize: 8
          property int blurPasses: 2
          property real blurBrightness: 0.8172
        }
      }
      property JsonObject border: JsonObject {
        property int thickness: 10
        property int rounding: 25
        property int smoothing: 20
      }
      property JsonObject bar: JsonObject {
        // left | right | top | bottom, or "omarchy" to follow Omarchy's own
        // bar position (shell.json, `omarchy bar position`).
        property string position: "left"
        // Caelestia bar.excludedScreens: screens (connector names) with no bar.
        property list<string> excludedScreens: []
        // A screen's own edge, as "screen=edge" (core/Screens.js); else `position`.
        property list<string> screenPositions: []
        property bool persistent: true
        property bool showOnHover: true
        property int innerWidth: 40
        property bool logo: true
        property string logoIcon: "omarchy"
        property bool power: true
        property bool focusTimer: false
        property JsonObject workspaces: JsonObject {
          property int shown: 5
          property string display: "shapes"
          property string focusedShape: "random"
          property string layoutClick: "right"
          property bool activeIndicator: true
          property bool activeTrail: true
          property bool occupiedBg: false
          property bool showWindows: true
          property int maxWindowIcons: 5
          property string specialDisplay: "icons"
          property bool specialShowWindows: true
        }
        property JsonObject activeWindow: JsonObject {
          property bool enabled: true
          property bool compact: false
        }
        property JsonObject apps: JsonObject {
          property bool enabled: false
          property bool showRunning: true
          property bool useAvailableSpace: true
          property bool showSettings: false
          property int maxShown: 8
          // Ordered app pins, groups and directory shortcuts (TaskbarApps.js).
          property var items: []
        }
        property JsonObject tray: JsonObject {
          property bool enabled: true
          property bool background: false
          property bool recolour: false
          property bool compact: false
          // Caelestia bar.tray.hiddenIcons: tray item ids never shown.
          property list<string> hiddenIcons: []
        }
        property JsonObject plugins: JsonObject {
          property bool enabled: true
          property bool compact: false
          // Widgets kept behind the pill's chevron. Empty (the default) means
          // every widget is pinned, so nothing has to be seeded at startup --
          // a list of pinned ids would have to be written before the plugin
          // registry has finished loading, and would miss the late ones.
          property list<string> unpinned: []
          // Widgets left out of the bar altogether (the plugin keeps running;
          // only its bar widget isn't made), like tray.hiddenIcons.
          property list<string> hidden: []
        }
        // Which items sit in the bar's start, center and end sections, in
        // order (core/BarLayout.js). Empty means the default order, so a
        // fresh install writes nothing; a missing item is put back by
        // BarLayout.resolve in its default place.
        property JsonObject layout: JsonObject {
          property list<string> start: []
          property list<string> center: []
          property list<string> end: []
          // Built-ins and widgets taken off the bar ("Not in the bar"), kept off until added back.
          property list<string> removed: []
          // Bar widgets already offered once (BarLayout.adoptNew): one that
          // isn't here is new, and goes on the bar. `adopted` is false until
          // the first adoption, which only places Omarchy's own bar's widgets.
          property list<string> seen: []
          property bool adopted: false
          // Widgets adoption put on the bar since Settings › Taskbar was last
          // open: marked New there.
          property list<string> fresh: []
          // Behind the chevron (BarLayout.render): items placed there, and
          // with maxShown > 0 the shown icons after it past that many.
          property list<string> drawer: []
          // Hidden with their eye in Settings › Taskbar: items with no switch
          // of their own (workspaces, the chevron, a widget placed on its own).
          property list<string> hidden: []
          property int maxShown: 0
          // Only the essentials and the favourites (ids) on the bar, the rest
          // behind the chevron (BarLayout.minimal). The lists above stay as
          // they are.
          property bool minimal: false
          property list<string> favourites: []
          // Keep the chevron folded away until the pointer is on its section.
          property bool chevronOnHover: false
          // Settings › Taskbar's add list: Omarchy's versions of built-ins too.
          property bool showDuplicates: false
        }
        property JsonObject clock: JsonObject {
          property bool enabled: true
          property bool showIcon: true
          property bool showDate: false
          property bool showMonth: false
          property bool showSeconds: false
          property bool background: false
        }
        property JsonObject status: JsonObject {
          property bool lockStatus: true
          property bool audio: false
          property bool microphone: false
          property bool network: true
          property bool bluetooth: true
          property bool battery: true
          property bool peripheralBattery: false
          property bool keepAwake: true
          property bool update: true
          property bool notifications: true
          property bool bluetoothConnectedOnly: false
          property bool microphoneInUseOnly: false
          property bool kbLayout: false
        }
        property list<string> peripheralBatteryExcluded: []
        property JsonObject popouts: JsonObject {
          property bool statusIcons: true
          property bool tray: true
          property bool activeWindow: true
        }
        property JsonObject scroll: JsonObject {
          property bool workspaces: true
          property bool volume: true
          property bool brightness: true
        }
      }
      property JsonObject dashboard: JsonObject {
        property bool enabled: true
        property bool showOnHover: true
        property bool clockSeconds: false
        property bool mediaGif: true
        // A GIF or picture of the user's own in the bongo cat's place.
        property string mediaGifPath: ""
        property bool lyrics: true
        property bool visualiser: true
        property JsonObject tabs: JsonObject {
          property bool dashboard: true
          property bool media: true
          property bool performance: true
          property bool weather: true
          property bool notes: false
          property bool focus: false
        }
        property list<string> tabOrder: ["dashboard", "media", "performance", "weather", "focus", "notes"]
        // Tabs taken off Settings' list with their bin ("Add tab" lists them).
        property list<string> removedTabs: []
        property string profileShape: "pill"
        property bool splash: false
        property bool gifColour: false
        property bool mediaShapes: false
        property bool mediaShapeColours: true
        property bool mediaVisuals: false
        property JsonObject performance: JsonObject {
          property bool showCpu: true
          property bool showGpu: true
          property bool showMemory: true
          property bool showStorage: true
          property bool showNetwork: true
          property bool showBattery: true
        }
      }
      property JsonObject launcher: JsonObject {
        property bool enabled: true
        property int maxShown: 7
        property int maxWallpapers: 9
        property string actionPrefix: ">"
        // Typing this walks the Omarchy menu inside the launcher.
        property string menuPrefix: ":"
        property bool vimKeybinds: false
        property bool dangerousActions: true
        property int dragThreshold: 50
        // What `omacale wallpapers` / `themes` (the optional picker binds) open:
        // "omacale" (the launcher carousel) or "omarchy" (Omarchy's own menu).
        property string wallpaperPicker: "omacale"
        property string themePicker: "omacale"
        property list<string> favouriteApps: []
        property list<string> hiddenApps: []
        property bool fuzzy: false
        property bool rankByUse: false
        property bool rowButtons: false
        property string fieldPrefix: "@"
        property bool wallpaperTabs: false
      }
      property JsonObject session: JsonObject {
        property bool enabled: true
        property bool gif: true
        property bool vimKeybinds: false
        property int dragThreshold: 30
        property string sleepAction: "hibernate"
        property string menu: "omacale"
        property string style: "drawer"
        property bool dialConfirm: true
        property bool dialChips: true
        property string dialTrack: "rim"
        property real gifSpeed: 0.7
        property string gifPath: ""
        property bool extraButtons: true
        property string extraStyle: "compact"
        property list<string> order: ["logout", "shutdown", "gif", "hibernate", "reboot", "lock", "screensaver"]
        property list<string> hidden: []
        property JsonObject icons: JsonObject {
          property string logout: ""
          property string shutdown: ""
          property string hibernate: ""
          property string reboot: ""
          property string lock: ""
          property string screensaver: ""
        }
        property JsonObject commands: JsonObject {
          property string logout: ""
          property string shutdown: ""
          property string hibernate: ""
          property string reboot: ""
          property string lock: ""
          property string screensaver: ""
        }
      }
      property JsonObject overview: JsonObject {
        property bool enabled: true
        property string position: "middle"
        property bool detached: false
        property int gap: 48
        property int rows: 2
        property int columns: 5
        property real scale: 0.18
        property bool hideEmptyRows: true
        property bool previews: true
        property bool showIcons: true
      }
      property JsonObject sidebar: JsonObject {
        property bool enabled: true
        // The fork's sidebar.position: auto | left | right.
        property string position: "auto"
        property int width: 430
      }
      property JsonObject lock: JsonObject {
        property bool enabled: false
        property bool weather: true
        property bool fetch: true
        property bool media: true
        property bool resources: true
        property bool notifs: true
        property bool hideNotifs: true
        property bool recolourLogo: true
        property bool blur: true
        property bool useWallpaper: true
        property bool revealPassword: false
        property string profilePicShape: "clamShell"
        property bool sessionControls: false
        property real blankAfter: 5
        property bool autoFellBack: false
        property string fellBackVersion: ""
      }
      property JsonObject utilities: JsonObject {
        property bool enabled: true
        property int width: 430
        property int maxToasts: 4
        property JsonObject toasts: JsonObject {
          property bool chargingChanged: true
          property bool gameModeChanged: true
          property bool dndChanged: true
          property bool audioOutputChanged: true
          property bool audioInputChanged: true
          property bool nowPlaying: false
        }
        property JsonObject toggles: JsonObject {
          property bool wifi: true
          property bool bluetooth: true
          property bool mic: true
          property bool settings: true
          property bool gameMode: true
          property bool dnd: true
          property bool nightlight: false
          property bool focus: false
        }
        // Their order (core/ListOrder.js; empty is the built-in one), and the
        // ones taken off Settings' list ("Add entry" lists them).
        property list<string> toggleOrder: []
        property list<string> removedToggles: []
        // The fork's utilities.cards (utilitiesconfig.hpp).
        property JsonObject cards: JsonObject {
          property bool keepAwake: true
          property bool recorder: true
          property bool quickToggles: true
        }
      }
      property JsonObject notch: JsonObject {
        property bool enabled: true
        property int showDuration: 4000
        property int maxTitleWidth: 260
        property bool showArtist: true
        property bool artistFirst: true
        property bool showOnEmptyWorkspace: true
        property bool showWithWindows: true
        property bool alwaysCompact: false
        property bool compactWithWindows: true
        property bool showClock: false
        property bool showMusic: true
        property bool showDate: true
        property bool showClockSeconds: false
        property string clockLayout: "stacked"
        property string dateFormat: "ddd d MMM"
        property string expandMode: "hover"
        property bool showMediaControls: true
        property bool showFocus: true
        property bool showFocusControls: true
      }
      property JsonObject focus: JsonObject {
        property int focusMins: 25
        property int shortBreakMins: 5
        property int longBreakMins: 15
        property int cyclesBeforeLongBreak: 4
        property bool autoPlay: true
        property bool autoDnd: true
        property bool chime: true
        property int streakThresholdMins: 30
        property int dailyGoalMins: 240
        property bool screenTime: true
        property string subjects: ""
      }
      property JsonObject osd: JsonObject {
        property bool enabled: true
        property int hideDelay: 2000
        property bool enableBrightness: true
        property bool enableMicrophone: false
        property bool toasts: true
        // "all" | "focused" | a screen's name (core/Screens.js targetFor).
        property string screen: "all"
        property bool autoFellBack: false
        property string fellBackVersion: ""
      }
      property JsonObject display: JsonObject {
        property int cursorSize: 0
        property string zeroScaling: "auto"
        // One brightness for every display (Settings › Display, the Displays card).
        property bool linkBrightness: false
        // Open the display-switch menu when a display is connected.
        property bool quickOnConnect: false
        // Night light (services/NightLight.qml): temperature when on, and
        // the schedule ("off", "sun" = sunset to sunrise, "custom").
        property int nightTemp: 4000
        property string nightSchedule: "off"
        property string nightFrom: "20:00"
        property string nightTo: "07:00"
      }
      property JsonObject background: JsonObject {
        // Screens without the desktop clock and visualiser.
        property list<string> excludedScreens: []
        property JsonObject desktopClock: JsonObject {
          property bool enabled: false
          property real scale: 1.0
          property string position: "bottom-right"
          property int x: -1
          property int y: -1
          property string style: "classic"
          property string surfaceStyle: "glass"
          property bool invertColors: false
          property JsonObject background: JsonObject {
            property bool enabled: false
            property real opacity: 0.7
            property bool blur: true
          }
          property JsonObject shadow: JsonObject {
            property bool enabled: true
            property real opacity: 0.7
            property real blur: 0.4
          }
          property JsonObject options: JsonObject {
            property bool showSeconds: false
            property bool showDate: true
            property string colorRole: ""
            property string shape: "Cookie9Sided"
            property bool constantlyRotate: false
            property bool timeIndicators: true
            property string hourHandStyle: "classic"
            property string minuteHandStyle: "classic"
            property string secondHandStyle: "line"
            property string dialNumberStyle: "full"
            property string dateStyle: "bubble"
            property string orientation: "vertical"
            property string font: "gsans"
            property string boldColor: "inverseSurface"
            property string softColor: "primary"
            property string alignment: "left"
            property string weight: "medium"
            property string labelFontWeight: "light"
            property string timeColor: ""
            property string labelColor: "onSurface"
            property int fontSize: 84
            property int labelFontSize: 42
            property bool showDateAndWeather: true
          }
        }
        property JsonObject desktopLyrics: JsonObject {
          property bool enabled: false
          property bool overlay: false
          property bool autoHideFullscreen: true
          property bool autoHideTiled: true
          property real scale: 1.0
          property string position: "bottom-center"
          property string style: "apple"
          property int x: -1
          property int y: -1
          property int width: 480
          property int alignment: 1
          property string surfaceStyle: "glass"
          property bool invertColors: false
          property JsonObject background: JsonObject {
            property bool enabled: false
            property real opacity: 0.7
          }
          property JsonObject shadow: JsonObject {
            property bool enabled: true
            property real opacity: 0.7
            property real blur: 0.4
          }
          property JsonObject options: JsonObject {
            property int lineCount: 0
            property string fontWeight: "bold"
            property bool wordLift: true
            property bool depthBlur: true
            property bool showInstrumentalDots: true
            property bool showBackingVocals: true
            property bool duetOppositeAlign: true
            property string secondaryTextMode: "auto"
            property bool lineSyncedSweep: false
            property bool fadeEdges: true
            property string fontFamily: "body"
            property string verticalAnchor: "center"
            property string activeColor: "auto"
            property string unsungColor: "auto"
            property string inactiveColor: "auto"
          }
        }
        property JsonObject desktopWidgets: JsonObject {
          property bool enabled: false
          property string position: "top-right"
          property int columns: 2
          property bool hideWithWindows: true
          property string surfaceStyle: "glass"
          property real opacity: 0.7
          property bool blur: true
          property real scale: 1.0
          // Always replaced whole (services/DeskWidgets.qml).
          property var entries: [{ id: "weather", enabled: true }, { id: "pomodoro", enabled: true }, { id: "calendar", enabled: true }]
        }
        property JsonObject visualiser: JsonObject {
          property bool enabled: false
          property bool autoHide: true
          property bool blur: false
          property real rounding: 1
          property real spacing: 1
          // The fork's backgroundconfig.hpp BackgroundVisualiser, less `renderer`.
          property string style: "aurora"
          property string position: "bottom"
          property string layout: "split"
          property bool mirrored: false
          property real heightScale: 0.4
          property real opacity: 0.75
          property real centerGap: 0.2
          property string gradientMode: "tritone"
          property string primaryColorRole: "primary"
          property string secondaryColorRole: "inversePrimary"
          property string accentColorRole: "tertiary"
          property real glow: 0.35
          property real sensitivity: 1
          property int attackMs: 45
          property int decayMs: 220
          property real beatReactivity: 0.5
          property bool monstercat: true
          property string idleMode: "ambient"
          property real idleTimeout: 3
          property JsonObject options: JsonObject {
            property bool peakCaps: true
            property int auroraLayers: 3
            property real auroraSpeed: 0.85
            property real auroraShimmer: 0.65
            property int waveLayers: 2
            property real waveFill: 0.45
            property real waveCrest: 2.5
            property real dotSize: 1
            property bool dotTrails: true
            property real glowSpread: 0.8
            property bool glowAllEdges: false
          }
        }
      }
      property JsonObject updates: JsonObject {
        property bool auto: true
        property int interval: 6
      }
      property JsonObject general: JsonObject {
        property bool clock24: true
        property string weatherLocation: ""
        property string units: "metric"
        // Settings opens as a window of its own, as the fork's, not a drawer.
        property bool settingsWindow: false
      }
      property JsonObject notifs: JsonObject {
        // Where the toasts show: "all" | "focused" | a screen's name.
        property string screen: "all"
        property int groupPreviewNum: 3
        property bool openExpanded: false
        property JsonObject popups: JsonObject {
          property bool enabled: true
          property bool framed: true
          property int width: 430
        }
        property bool autoFellBack: false
        property string fellBackVersion: ""
      }
      property JsonObject services: JsonObject {
        property int mediaUpdateInterval: 500
        property int resourceUpdateInterval: 1000
        property int volumeStep: 5
        property int brightnessStep: 5
        property int visualiserBars: 60
        property string lyricsBackend: "lrclib"
      }
      property JsonObject liquid: JsonObject {
        property bool enabled: false
        property string preset: "balanced"
        property string style: "slide"
        property JsonObject drawers: JsonObject {
          property bool dashboard: true
          property bool launcher: true
          property bool session: true
          property bool utilities: true
          property bool sidebar: true
          property bool popouts: true
          property bool osd: true
          property bool settings: true
          property bool overview: true
        }
        property real stiffness: 170
        property real damping: 18
        property real bulge: 0.6
        property bool neck: true
        property real neckWidth: 20
        property real narrow: 0.07
        property bool rounding: true
        property real sag: 220
        property real wobble: 260
        property JsonObject detach: JsonObject {
          property bool neckBreak: true
          property bool ripples: true
          property bool stray: true
        }
      }
      property JsonObject morph: JsonObject {
        property bool enabled: false
      }
      property JsonObject preset: JsonObject {
        property string active: "default"
        property bool snow: true
        property real snowAmount: 0.5
        property bool snowOnBattery: false
        property bool barSnow: true
      }
      property JsonObject glass: JsonObject {
        property bool enabled: false
        property real opacity: 0.36
        property string tone: "milk"
        property real toneAmount: 0.35
        property real light: 1.0
        property bool pointer: true
        property bool tuneBlur: true
        property int frost: 5
        property real bevel: 18
        property bool lens: true
        property real lensFrost: 0.3
        property real dome: 0.35
        property real refraction: 1.0
        property real dispersion: 0.35
        property bool motion: true
        property bool nested: true
      }
    }
  }
}
