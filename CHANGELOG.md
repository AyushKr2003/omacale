# Changelog

What changed in each version of Omacale, newest first. Versions are the ones in `manifest.json`. Each version bump adds its own entry in the same commit.

## 0.85.0 - 2027-01-03

### Added
- **Notifications**: popups grow out of the corner of the frame, as Caelestia's do. They still float over a fullscreen window, with Islands and with the bar hidden. To keep them floating everywhere, turn off Settings › Services › Notifications › Attach to frame (#57, thanks @whogotpwned)
- **Notifications**: "Preview popup" in the same settings shows a sample

### Fixed
- **Notifications**: with the side panels on the left, popups come in from and leave to the left
- **Notifications**: the popup handover installs and loads on current Omarchy dev, whose notification card uses a script from elsewhere in the shell

## 0.84.0 - 2027-01-03

### Added
- **launcher**: an emoji picker. Type `>emoji`, or run `omarchy-shell omacale emoji` (`SUPER + CTRL + E` in `keybinds.lua`, off until you uncomment it). Enter inserts the emoji into the window you were in, Shift+Enter copies it, Ctrl+F keeps it as a favourite and Ctrl+T changes the skin tone. The list is Omarchy's own
- **bar**: a focus timer, off by default, in Settings › Taskbar. It shows the time left; click starts and pauses it, right-click skips and middle-click opens the Focus tab
- **tray**: "Hide from tray" in an icon's menu. Settings › Tray brings the icon back
- **sidebar**: Side, in Settings › Sidebar, keeps the sidebar, utilities, session menu, toasts and OSD on the left or the right whatever the bar's edge

### Changed
- **notifications**: a notification that is replaced fades to its new text

### Fixed
- **lock, notifications, OSD**: work with current Omarchy dev (4.6.0.r10256), and Omarchy's list of panels knows which ones Omacale can open
- **launcher**: the first category tab is no longer cut off

## 0.83.0 - 2027-01-03

### Added
- **bar**: Minimal, in Settings › Panels › Taskbar. The clock, network, Bluetooth, battery, recording and power stay on the bar, and the other icons and widgets, new ones too, go behind the chevron. Pin the ones you want to keep out. Turning it off brings your own layout back as it was (#59)

### Fixed
- **bar**: the chevron stays open while the keyboard cursor is on one of its items

## 0.82.0 - 2027-01-03

### Added
- **colours**: Follow wallpaper, in Settings › Wallpaper & style › Colours. The Material palette takes its colour from the current wallpaper and changes with it, while your Omarchy theme stays as it is. Previewing wallpapers doesn't change it, and turning it off brings your own seed colour back (#58)

### Fixed
- **launcher**: a wallpaper picked in the carousel is kept after a restart on current Omarchy dev

## 0.81.2 - 2026-12-28

### Fixed
- **launcher**: typing after `:` finds menu entries again on current Omarchy dev, by their path too (`:install steam`)

## 0.81.1 - 2026-12-28

### Fixed
- **settings**: searching no longer freezes on short words, and results follow every keystroke (#55, by @whogotpwned, #56)
- **settings**: the search field has the keyboard as soon as Settings opens, in the drawer and the window; `↓` or `Enter` moves on to the results, or to the page list when nothing is typed (by @whogotpwned, #56)
- **launcher**: wallpapers, themes and the calculator are looked up only when you open them (by @whogotpwned, #56)
- **bar**: a plugin's widget is created once at startup instead of twice (by @whogotpwned, #56)

## 0.81.0 - 2026-12-27

### Added
- **winter**: the snow on the bar's pills has weight. Clumps break off and fall when you press a pill, open its popout or switch workspace, and it slowly grows back
- **winter**: the hat and its pompom swing when you hover or press the logo, and the active workspace's snowflake spins the way you went
- **winter**: falling snow swirls together, takes a soft gust on a workspace switch, and settles into natural drifts. The bar's snow, hat and snowflake come to rest within about 2 seconds, and stay still on battery unless Snow on battery is on

## 0.80.0 - 2026-12-27

### Added
- **presets**: Settings › Presets, with Default and Winter. A preset is laid over your settings and never changes them, so Default is always your own look again
- **winter**: an icy blue scheme, and snowflakes that drift in the wind and settle along the bottom of the desktop, faintly behind the dashboard too. They pause under windows and, unless you say otherwise, on battery
- **winter**: snow on the bar's pills, a hat on the logo, and a snowflake for the active workspace and the clock's icon

## 0.79.2 - 2026-12-27

### Fixed
- **OSD**: the OSD handover applies on current Omarchy dev (r9789) again, instead of being refused and leaving Omarchy's own OSD in place

## 0.79.1 - 2026-12-27

### Fixed
- **lock screen**: works on Omarchy 4.0.5, 4.6.1, 4.6.2 and 4.6.3, and on current Omarchy dev, instead of being refused as unverified (#53; 4.6.2 and 4.6.3 by @whogotpwned, #54)
- **lock screen**: another lock screen plugin is detected before anything is changed, and Settings and `lock-screen status` name it (by @whogotpwned, #54)
- **lock screen**: fingerprint is offered only while the reader is ready, on an Omarchy that reports it

## 0.79.0 - 2026-12-26

### Added
- **colours**: Tune colours (Settings › Wallpaper & style › Colours, with the Omarchy palette): panel darkness, tint and solidity, accent softness, accent and second accent, saved per theme. Auto-tune picks a start from the theme and wallpaper; Reset brings the theme's own colours back

## 0.78.0 - 2026-12-26

### Added
- **bar**: Show chevron on hover (Settings › Taskbar, at the chevron): it stays hidden until the pointer is on its part of the bar; off by default

## 0.77.2 - 2026-12-25

### Fixed
- **session**: the power dial no longer flashes a red power icon as it opens and closes when the bar has no power button there

## 0.77.1 - 2026-12-25

### Fixed
- **bar**: a widget whose mark is a single icon keeps it at small UI scales, instead of the generic stand-in

## 0.77.0 - 2026-12-25

### Added
- **session**: a full-screen power dial in place of the drawer, with Settings › Session › Style › Radial dial. It has the drawer's buttons, order, icons and commands; Shutdown and Reboot ask for a second press

## 0.76.1 - 2026-12-25

### Changed
- **lyrics**: only lrclib.net is asked by default. Word-by-word lyrics, which also ask lyrics-api.boidu.dev and LyricsPlus, are turned on with Settings › Services › Lyrics backend › Auto

## 0.76.0 - 2026-12-25

### Added
- **settings**: search results sit under the path of the page they are on, and each part of the path opens it, by mouse or keyboard (#51, @olandese)
- **settings**: Scroll speed, in Motion, for Omacale's own scroll views (#46, @olandese)
- **bar**: the focused workspace can show its Omarchy layout, and a click on it cycles the layout; off by default (#47, @olandese)
- **bar**: the clock can show the month after the day; off by default (#49, @olandese)

### Fixed
- **drawers**: much smoother on integrated graphics at 4K: the background's empty pixels are no longer drawn (#52, @Roaster4ever)
- **osd**: comes out when hovering anywhere beside it, not only at the exact middle of the edge (#46, @olandese)
- **bar**: Omarchy's own widgets and panels get each screen's bar size, and know when the session is locked (#45, @olandese)
- **network**: a wired connection that was disconnected from the popout can be connected again there (#45, @olandese)

## 0.75.4 - 2026-12-25

### Fixed
- **shell**: no crash when a monitor goes away, on wake or unplug (#48, @olandese)
- **bar**: the workspaces follow a monitor that dropped and came back, instead of staying on 1 (#50, @olandese)
- **lock screen**: another plugin's lock screen is never overwritten or removed (#42, @LwgyDev)
- **lock screen**: the lock icon grows and shrinks with the card as it opens and closes
- **dashboard**: the tab underline moves with the tab (#43, @LwgyDev)

## 0.75.3 - 2026-12-25

### Fixed
- **lyrics**: word timings made for another version of the song (the album's, under a music video with an intro) are moved to fit what is playing, or give way to lrclib's lines when the two are cut differently
- **lyrics**: fetched again when a browser reports the song's length after its title

## 0.75.2 - 2026-12-25

### Changed
- Settings, window info and the lock card shrink with the UI scale below 100%, like every other drawer, instead of keeping their size around smaller contents

### Fixed
- **settings**: the page has the same margin on the left and the right

## 0.75.1 - 2026-12-25

### Fixed
- **settings**: the rows no longer get narrower, with wide margins beside them, when the UI scale is below 100%

## 0.75.0 - 2026-12-25

### Added
- **lock**: with no notifications to show, Caelestia's dino picture; click it to play. Space and the up and down arrows play while the password is empty, any other key goes to the password as always
- **lock**: Settings › Lock screen › Profile picture shape
- **lock**: the forecast on tall screens reads by the hour

### Changed
- **lock**: the weather card's corners match the other cards

### Fixed
- small text could draw as gibberish until the next restart ("Lsk ljai" for "Num lock"): the bundled fonts now load before any text is laid out

## 0.74.0 - 2026-12-25

### Added
- **lyrics**: word by word on the desktop, as Caelestia's karaoke: each word fills and lifts as it is sung, backing vocals sit under the line, and a duet's second singer takes the other side. Songs without word timing keep their lines as before
- **lyrics**: Settings › Services › Lyrics backend. Auto also asks lyrics-api.boidu.dev and LyricsPlus, which are sent the title, artist, album and length of what plays; "LRCLIB only" keeps to lrclib.net

## 0.73.4 - 2026-12-25

### Fixed
- **launcher**: hides the apps Omarchy hides again after the latest Omarchy update
- **launcher**: Theme and Background in the Omarchy menu open Omacale's pickers again
- **launcher**: the Snapshots menu is filled again

## 0.73.3 - 2026-12-25

### Changed
- **bar**: the idle indicator stack is a clean stack of chips with one sharp icon in front, instead of three icons showing through each other

### Fixed
- **bar**: panels of hosted Omarchy widgets (Agents, ...) are blurred behind while the shell is transparent, so they can be read over a window

## 0.73.2 - 2026-12-25

### Fixed
- **bar**: with no indicator active, the indicators widget shows its stack again after the latest Omarchy update, instead of nothing

## 0.73.1 - 2026-12-25

### Fixed
- **bar**: a tray menu closes when the pointer moves on to another bar item

## 0.73.0 - 2026-12-25

### Added
- **settings**: Settings can open as a floating window, and picks which screen its changes are for
- **settings**: new pages for updates and shell assets, reorderable lists for desktop widgets, dashboard tabs and quick toggles, a reset button beside changed settings, and a live preview of the visualiser
- **desktop**: while arranging, a click on a widget, the clock or the lyrics opens a panel with its options, and the clock and the lyrics can be resized by their corner
- **desktop lyrics**: font, line colours, where the current line sits, and the card's surface
- **widgets**: a countdown can have a title and date of its own, and At a glance can hide the weather or the Bluetooth battery
- **themes**: a theme can set Omacale's colours outright with an `omacale.toml`
- **bar**: its thickness can be set

### Changed
- **settings**: pages are grouped anew: taskbar, launcher, dashboard and the other panels are under Panels, and frame, glass and motion under Shell Tokens
- **desktop**: the widgets, the cookie clock and their Material shapes are drawn closer to the fork's
- **desktop**: arranging no longer dims an empty desktop

### Fixed
- **transparency**: see-through frames lost most of their colour, which left the Settings frame nearly black

## 0.72.0 - 2026-12-25

### Added
- **visualiser**: five desktop styles (aurora, bars, wave, dots, glow), with position, layout, colours, gradient, glow, beat reaction and a choice of what it does in silence
- **sidebar**: a click on the dinosaur in the empty sidebar starts a small game
- **bar**: a crescent logo
- **transparency**: Omacale sets Hyprland's blur while the shell is transparent, with its size and passes in Settings. Your own blur is put back when it goes off

### Changed
- **desktop**: the cookie clock and the widget cards are drawn closer to the fork's
- **settings**: the screen behind Settings is no longer dimmed while the shell is transparent

## 0.71.0 - 2026-12-24

### Added
- **weather**: a one-line summary of the day, and an hourly view beside the 7-day one: a temperature curve, icons and the chance of rain, 12 hours at a time over the week
- **dashboard**: the tabs can be reordered in Settings › Dashboard
- **dashboard**: a choice of outline for the profile picture, and Hyprland's splash line in the bubble beside it (off by default)
- **media**: the bongo cat can take the theme's colour, give way to a shape that moves with the music, or take the place of the lyrics in the Media tab (all off by default)
- **lyrics**: a timing offset in steps of 100 ms and a refresh button in the Media tab's lyrics menu. The desktop lyrics follow the offset, and a new song starts at 0
- **launcher**: `@` and a letter searches one field, such as `@c game` for categories; the prefix can be changed or turned off
- **launcher**: All, Text, Images and Files filters over the clipboard history
- **launcher**: fuzzy search, most-used apps first (the counts stay on this computer), favourite and hide buttons on app rows, and a tab per wallpaper folder. All off by default: Settings › Launcher

### Changed
- **launcher**: in `>clipboard`, Tab and Shift+Tab switch the filter instead of moving through the list, unless vim keybinds are on
- **launcher**: the clipboard preview shows an entry's size and colour, and keeps the monospace font for code
- **dashboard**: reopens on the tab it was closed on by name, so turning tabs on or off no longer shifts it

### Known issues
- The shell crashed a few times while opening the launcher right after starting, in repeated automated tests only. The cause is not known yet

## 0.70.0 - 2026-12-24

### Added
- **bar**: a notifications popout with do not disturb, the unread count and Clear all; right-click the icon to toggle do not disturb
- **bar**: a battery icon and popout for mice, keyboards, headsets and controllers, with a switch per device. Off by default: turn it on in Settings › Taskbar › Status icons › Peripheral batteries
- **lock**: the password field shows when the fingerprint reader is checking a finger or didn't recognise one

### Changed
- **bar**: the audio popout has a tall volume slider beside the devices and a volume row per app; devices go by their short names
- **bar**: tray menus and the caps / num lock popout are drawn on cards
- **bar**: the logo reacts to hover and press, and a small change in a window title no longer fades the whole title

### Fixed
- **osd, lock**: both work again on Omarchy dev 4.6.0.r9538, which had changed the files they hook into
- **lock**: the screen-off delay applies on that Omarchy too, and a new handover no longer needs a shell restart to show
- **osd**: after being handed back to Omarchy, it is tried again once per Omacale version without `omacale upgrade`

## 0.69.0 - 2026-12-24

### Added
- **islands**: no screen frame; the bar, notch and drawers float as separate rounded islands. The bar can be one piece, a pill per section or a pill per widget, with adjustable gaps and padding. On a top bar with an empty middle, the notch and dashboard sit in the bar's row. Off by default: turn it on in Settings › Frame › Islands

### Fixed
- **glass**: switching glass on while the shell runs no longer draws the frame and drawers squeezed until a restart
- **bar**: the window title is measured in the font it is drawn in

## 0.68.1 - 2026-12-24

### Fixed
- **desktop**: the desktop lyrics no longer fall up to a second behind the song, and each line changes when it is due

## 0.68.0 - 2026-12-24

### Added
- **desktop**: synced lyrics on the wallpaper, from the same lrclib.net lookup as the Media tab. Four styles, one, three or five lines, an optional sweep across the current line, and dots through instrumental gaps. Right-click to drag them; they can sit above windows, and hide for tiled or fullscreen ones. Off by default: turn them on in Settings › Panels › Desktop › Desktop lyrics

## 0.67.0 - 2026-12-24

### Added
- **desktop**: four more clock styles beside the classic one: cookie (an analogue dial), pixel, stacked and smooth (with the date and weather). Pick one in Settings › Panels › Desktop › Desktop clock; each shows its own options
- **desktop**: drag the clock. Right-click it, or a widget, to arrange: it snaps to the edges, the centre and the widgets, with widgets on or off. Tidy up, or choosing a Position, puts it back

## 0.66.0 - 2026-12-24

### Added
- **desktop**: image, sticker and text widgets. They are sized freely and can be added as many times as you like. Pick pictures and GIFs with Omacale's file picker, and type text while arranging, with a choice of size, colour, alignment and backdrop. Only files on this computer are loaded

## 0.65.0 - 2026-12-24

### Added
- **desktop**: five more widgets: to-dos, notes, a user card, At a glance and a weather pill. To-dos can be ticked off or binned and notes browsed and pinned from the desktop; adding and editing open the dashboard's Notes tab, so those buttons need it on
- **desktop**: the calendar widget shows how many to-dos are open

## 0.64.0 - 2026-12-24

### Added
- **desktop**: widgets on the wallpaper: weather, focus timer, calendar, battery, countdown, resources and media. Each comes in several sizes, and small ones in many shapes. Right-click one to arrange them: drag to move, drag the corner to resize, click for its options. They hide while tiled windows cover the desktop. Off by default: turn them on in Settings › Panels › Desktop
- **ipc**: `omarchy-shell omacale widgets edit|done|toggle` to arrange them from a key

## 0.63.0 - 2026-12-24

### Added
- **dashboard**: a Focus tab with the timer and its presets, the streak and rest days, a daily goal, countdowns to dates, study time by subject, and a 16-week heatmap. Off by default: turn it on in Settings › Dashboard › Tabs › Focus
- **dashboard**: screen time per app, in the Focus tab. Recorded only while that tab is on, kept for 30 days on this computer, and paused while the screen is locked or idle. It has its own switch in Settings › Panels › Focus timer

### Fixed
- **bar**: the active window is known right after the shell starts, instead of only once the focus moves
- **notch**: its text no longer logs font binding loops

## 0.62.0 - 2026-12-23

### Added
- **dashboard**: a Notes tab. To-dos have due dates, daily habits with a streak, sorting and a trash; notes are written in Markdown and can be pinned and coloured. The dashboard stays open and has the keyboard while you type, and Escape goes back a step at a time. Off by default: turn it on in Settings › Dashboard › Tabs › Notes

## 0.61.0 - 2026-12-23

### Added
- **focus timer**: study sessions with short and long breaks, or a stopwatch. It survives a shell restart, keeps study time per day and subject with a streak, and turns do not disturb on while you focus. Start it with the new quick toggle (off by default) or `omarchy-shell omacale focus toggle`; its settings are in Settings › Panels › Focus timer
- **notch**: shows the focus timer while a session is under way, with pause, 5 more minutes, skip, subject and reset

## 0.60.0 - 2026-12-23

### Added
- **notch**: a pill at the top centre with the playing track, its cover and a few music bars, and an optional clock. Hover it (or click it) for previous, play and next. It shrinks while windows are open, and gives way to the dashboard, launcher, overview, Settings and fullscreen windows. On by default; everything about it is in Settings › Panels › Notch

## 0.59.3 - 2026-12-02

### Fixed
- **visualiser**: starting or stopping the visualiser (the dashboard's Media tab, the desktop visualiser) no longer changes PipeWire's latency, which made some USB headsets click. cava now asks for the graph's own quantum (#41)

## 0.59.2 - 2026-11-30

### Fixed
- **lock screen**: the card stays at Caelestia's 70% of the screen height at every UI scale, so the media player and side cards keep their full size instead of being squeezed on scaled 1080p screens
- **lock screen**: the right-hand column stays inside the card. The profile picture reserves the clam shell's tight bounds rather than its full square, and the `~/.face` picture layer is sized to the clam shape so the mask lines up with the background
- **lock screen**: password characters no longer log "Unable to assign [undefined] to QString" on the first frame

## 0.59.1 - 2026-11-25

### Fixed
- **lock screen**: Omacale's lock screen is back on current Omarchy dev, whose lock service changed (password checks settle once; the screen turns off after a quiet spell even when a bound key like volume lit it). The new screen-off also follows Settings › Lock screen › Screen off, so "never" still never blanks
- **recording indicator**: shows while Omarchy records with `wf-recorder`, its fallback where `gpu-screen-recorder` can't run (Apple Silicon) (#40)
- **icons**: when the Material Symbols Rounded icon font is missing (a marketplace install never runs the installer that adds it), a notification says so and offers to install it, or to restart the shell if it was installed after the shell started. "Material Icons" is a different font (#38)

## 0.59.0 - 2026-11-13

### Added
- **lock screen**: optional session buttons (Settings › Lock screen › Session buttons, off by default). Hovering the resources card swaps CPU, memory and disk for logout, shutdown, sleep and reboot, using the session drawer's icons and commands. They work without the password, which is why they're off unless you turn them on. Ported from Caelestia (#1644)

## 0.58.0 - 2026-11-07

### Added
- **installer**: `omacale switch` toggles between Omacale and the bar it replaced, without uninstalling (`switch omarchy` / `switch omacale` to pick one). Omarchy's shell.json edits and Omacale's settings both stay, across reboots. The toasts, OSD and lock screen go back to Omarchy while you're away and return when you switch back (#36)

## 0.57.1 - 2026-11-07

### Fixed
- **bar plugins**: a hosted plugin whose background service isn't at its folder's root (its manifest's `entryPoints.service` points elsewhere) now starts on Omacale's bar, instead of failing with "failed to create hosted service"

## 0.57.0 - 2026-11-07

### Added
- **taskbar apps** (opt-in, Settings › Taskbar › Apps): pin apps, named app groups and folders in the bar, on any edge. Running apps you haven't pinned can show after a divider; click to open, focus or cycle windows, middle-click for a new window. A right-click menu (or Menu / Shift+F10 in bar focus) offers New window, Pin/Unpin, Close all windows and Quit application. Drag to reorder pins, or drag a running app in to pin it. Apps can also be pinned from Settings › Apps › App info, and launcher favourites imported once. Contributed by @mtolhuys (#37)
- **file picker**: can pick a folder, with a File system place in its sidebar; Enter on a folder opens it

### Fixed
- **taskbar apps**: Open on a group's menu puts the group's popout beside its icon rather than in the middle of the Apps strip

## 0.56.4 - 2026-11-03

### Fixed
- **bar**: hovering Omarchy's indicators widget now opens and closes it smoothly. The pill grows and shrinks on Caelestia's spatial curve instead of jumping, the active indicator stays put, and on leaving the inactive ones are clipped away as the pill shrinks instead of vanishing before it snaps shut

## 0.56.3 - 2026-11-03

### Fixed
- **lock screen**: the Omacale lock works again on the newest Omarchy dev (its lock service changed and was handed back to Omarchy's own screen); the screen-off delay still applies, and after a resume it never blanks sooner than Omarchy's 15s
- **lock screen**: after a suspend (a VT switch on NVIDIA) typing reaches the password field again without clicking it first

## 0.56.2 - 2026-11-01

### Fixed
- **battery popout**: the selected power profile always shows its name (Power saver, Balanced, Performance) next to its icon; switching profiles could leave it as a bare icon

## 0.56.1 - 2026-11-01

### Fixed
- **bar popouts**: keyboard navigation in the network and bluetooth popouts reaches every row of the list, including those scrolled out of sight, before moving on to Rescan / Discover and Settings, and the list scrolls to keep the cursor in view

## 0.56.0 - 2026-11-01

### Changed
- **bar popouts**: the network, bluetooth and battery popouts are redesigned after Caelestia's Material popouts (PR #2149). Network and bluetooth get a header card with the icon, status and on/off switch, and their networks or devices are joined rows with a spinner while connecting. The rows slide in as the popout opens, animate as the list changes, and scroll past five instead of growing the popout. Bluetooth discovery is now a Discover toggle button, and both popouts get a Settings button. The battery popout is a card that fills up to the charge level as it opens, with the power draw (or charge rate) in watts. The power profiles are a connected button group whose selected profile shows its name, and the performance-degraded warning animates in and out
- **bar popouts**: every popout grows out of the bar as it opens or switches, and its corners are now concentric with the cards inside it. The battery popout is 30px wider and the bluetooth popout 20px wider, to fit the new layout

## 0.55.11 - 2026-11-01

### Fixed
- **launcher**: the `:` menu's Setup › Language and Update › Kernel submenus list languages and kernels again instead of coming up empty, from Omarchy's newer `languages` and `kernels` providers (searching a language's English name finds it too)

## 0.55.10 - 2026-11-01

### Fixed
- **glass**: on Hyprland 0.57, a drawer opened over a special workspace (the scratchpad) now bends that workspace's windows instead of the ones under it, and the log no longer fills with `GlassBackdrop.qml` warnings

## 0.55.9 - 2026-11-01

### Changed
- **bar**: with no indicator on, Omarchy's indicator stack shows the last indicators: Stay awake in front, Do not disturb and Night light behind it. Hovering keeps Stay awake where it is and spreads the rest out away from it (upward in the end section of a side bar)

## 0.55.8 - 2026-11-01

### Changed
- **settings**: "Frame & motion" is now two pages. Frame has the border, corner rounding, drawer blending, shadow and the Glass link; Motion has everything that moves, with Animation duration and Drawer stretch under a new Timing section above the liquid settings

## 0.55.7 - 2026-10-31

### Added
- **lock**: Settings › Lock screen › Screen has "Screen off after locking" (`lock.blankAfter`): 5 seconds (the default, Omarchy's own), 15, 30, 60, 300 or Never. The cloned lock service is patched to read it live; if Omarchy changes the code it hooks, the service stays stock and blanks after 5 seconds

## 0.55.6 - 2026-10-31

### Added
- **utilities**: The recorder card has Record and Screenshot tabs. Record's menu is Omarchy's Capture › Screenrecord (no audio, desktop audio, desktop + mic, and webcam where there is one) and its main button reads "Record". Screenshot's menu is the rest of Capture (Screenshot, Text, QR Code, Color), with a screenshots list like the recordings one (open, folder, delete)
- **utilities**: Both lists hold at least 3 rows and grow with their entries up to 6 (all 6 unfolded)

### Changed
- **utilities**: Recording always uses the region picker, as Omarchy's menu does; the fullscreen/region choice is gone

## 0.55.5 - 2026-10-31

### Added
- **style**: Settings › Wallpaper & style › Colours has "Pure black panels" (`appearance.pureBlack`). In a dark scheme the frame and drawers are true black and the card steps are neutral greys just above it, to blend into a black monitor bezel. Off by default; light schemes ignore it

## 0.55.4 - 2026-10-31

### Added
- **taskbar**: Every row in Settings › Taskbar has an eye. Items with no switch of their own (workspaces, the chevron, recording, and widgets placed on their own, Omarchy's included) are hidden through the new `bar.layout.hidden`; they keep their place in the layout but are not drawn

## 0.55.3 - 2026-10-31

### Fixed
- **bar**: Follows Omarchy's split centre section (`centerBegin`, `center`, `centerEnd`): the widgets in them (indicators, weather, elsewhen, update) are found again, in Settings › Taskbar and on the bar. Widgets an earlier version marked seen without placing are placed once
- **bar**: The widget facade has the members Omarchy's bar API gained (`traySectionDragActive`, `traySectionPopoutOpen`, `notePopoutCard`, `popoutCardFor`)

## 0.55.2 - 2026-10-31

### Fixed
- **notifications**: The toast handover applies to Omarchy's reworked notification daemon again (instant closes; `refreshHeld` and `refreshHistory` are gone), so Omacale's toasts return instead of Omarchy's own
- **lock**: Follows Omarchy's new lock service. A video background is its poster only, as Omarchy dropped the live feed

## 0.55.1 - 2026-10-22

### Fixed
- **motion**: With Morph, opening a bar popout while Settings, the sidebar, the launcher or the dashboard is up turns that panel into the popout, as panel to panel does, instead of the panel staying open beside it; a panel let go just before (a hover-opened dashboard as the pointer reaches a bar icon) morphs too, from where it is

## 0.55.0 - 2026-10-22

### Added
- **motion**: Settings › Motion › Style chooses between Caelestia's curves, Liquid and the new Morph. With Morph, panels open and close quickly and their content rises and fades in; only one panel is up at a time, and opening another (dashboard, launcher, session menu, sidebar, utilities, Settings, the overview) turns the open one into it, its shape travelling and resizing into the new panel. Switching between bar popouts reshapes the popout the same way, dropping the old page and bringing the new one in. Morph follows the motion of Serpantinum's panels
- **glass**: Glass cards (Settings › Glass): the cards in the dashboard, utilities and the notification sidebar are clear glass of their own, bending the drawer's glass along their edge
- **glass**: Liquid while moving (Settings › Glass): a drawer or card that moves bends and splits the light harder for a moment, and settles as it stops
- **licensing**: THIRD_PARTY.md and LICENSES/ list the code ported from Serpantinum (AGPL-3.0-or-later), Vitreus (MIT) and pleamar (BSD-3-Clause), and those files carry their license and copyright; the manifest's license names all four

### Fixed
- **glass**: The glass lens is clearer by default (its own frost 0.3 instead of 0.5)

## 0.54.3 - 2026-10-22

### Fixed
- **notifications**: Omacale draws the toasts again on Omarchy rc, edge and dev, whose notification daemon was rewritten (live.json and history.json instead of one file per popup). The patch now fits both that daemon and stable 4.0.x's, so Omarchy's own toasts no longer show beside or instead of Omacale's; the sidebar reads the new history, Do Not Disturb comes from its quiet.json, and dismissing or clearing goes through the patched daemon (clearing used to delete every `*.json` there, which on the new layout would have taken the Do Not Disturb and snooze settings with it)
- **notifications**: Switching away from Omacale removes its notification clone even when the patch had been refused on it, instead of leaving a second, unpatched daemon running beside the next bar's; install refuses before cloning rather than after

## 0.54.2 - 2026-10-17

### Fixed
- **drawers**: Settings and the notifications sidebar no longer draw over each other; opening either closes the other (the session menu still sits beside the sidebar)
- **bar**: Opening Settings or the notifications sidebar dismisses an open status popout, including one held for the keyboard or left over from hovering a bar icon, so it no longer stays drawn over Settings or keeps the keys from the sidebar (thanks @lynxx007, #32)

## 0.54.1 - 2026-10-17

### Fixed
- **lock**: The lock screen hands over to Omacale again on Omarchy dev r7024 and later; its new lock service is verified, and the wrapper takes the service's new `fingerprintUnavailable` (passed on to Omarchy's own view only where it has it, so 4.0.4 still loads)
- **osd**: The volume and brightness OSDs reach Omacale again on Omarchy dev r7024 and later, whose `show()` passes a number formatter for its translations; the patch matches both that and 4.0.x

## 0.54.0 - 2026-10-17

### Added
- **session**: Settings › Session › Buttons reorders the drawer's buttons and hides any of them, the animation included; Lock and Screensaver can be compact (two half-size buttons side by side) or full size like the others, and get their own icon settings

### Fixed
- **colours**: The colours follow the Omarchy theme again. Qt 6.12 added a `Color` type of its own that hid Omarchy's theme colours, so the Omarchy palette was never built and a theme switch changed nothing; the Settings "Theme" swatch showed the wrong colour too

## 0.53.3 - 2026-10-14

### Fixed
- **tray**: The tray no longer leaves a double gap where it joins the plugin pill (or any neighbouring pill); the joined side drops its padding like the other entries (#26)

## 0.53.2 - 2026-10-14

### Fixed
- **desktop**: The desktop visualiser no longer pins the GPU at 100% while its bars are showing; each bar's height is read straight from its uniform instead of from a per-pixel copy of all of them (#27)

## 0.53.1 - 2026-10-14

### Fixed
- **tray**: Tray icons that give only an icon name and a theme path (Dropbox, for one) show in the bar and in Settings › Tray icons instead of a blank gap; the icon theme is tried first, as Omarchy and Caelestia do (#25)

## 0.53.0 - 2026-10-13

### Added
- **glass**: Real glass (Settings › Glass › Lens, on with glass): the frame and drawers show what is behind them themselves, rebuilt from the wallpaper and each window's own capture, so there is no screen capture of the shell to undo. The bevel bends it (with colour fringes), the body frosts it with its own blur (Frost, 0% is clear glass), magnifies it a little towards the middle (Magnify), and tones it as pleamar's glass does; the tint thickens over busy backgrounds so text on the glass stays readable
- **glass**: A gleam on the bevel where it catches the light, and a Bevel width setting

### Fixed
- **glass**: Turning Hyprland's blur off behind the shell (Transparency or Glass going off) now takes effect without a Hyprland reload

## 0.52.1 - 2026-10-13

### Changed
- **glass**: Glass is frosted by default, lighter than what is behind it as Vitreus's is, instead of a dark tint; the cards on it are faint veils, and secondary text is brighter so it still reads. The tone is Frosted, Clear or Smoked (Auto is gone and reads as Frosted)

## 0.52.0 - 2026-10-13

### Added
- **glass**: Glass (Settings › Glass, off by default): the frame and drawers turn to Vitreus's glass, translucent over Hyprland's blur and lit along their edge, with the light following the pointer over a drawer, a shadow only round them, and a clear, smoked or milky tone
- **glass**: While glass is on, Hyprland's blur is tuned for it (no grain, natural colour, a Frost slider for its strength); your own blur settings come back exactly when it is off

## 0.51.0 - 2026-10-13

### Changed
- **bar**: With none of its indicators active, Omarchy's Indicators widget is a small stack of three round chips instead of taking no room; hovering it spreads the stack out into every indicator. With some active, hovering the widget itself (no longer its neighbours) reveals the inactive ones

## 0.50.0 - 2026-10-13

### Added
- **motion**: Liquid motion (Settings › Motion, off by default): drawers move on springs, joined to the frame by a liquid neck, bulge on the overshoot and settle with a sag and a wobble; the window info panel and Settings break away from the bar with ripples and a stray drop. Presets (Subtle, Balanced, Bouncy) or Custom, per-drawer switches and a live preview

## 0.49.4 - 2026-10-13

### Fixed
- **display**: Settings › Display and its Profiles page say when Omarchy's mirror toggle is overriding hyprmoncfg's layouts and profiles, with a button to stop mirroring (#23)

## 0.49.3 - 2026-10-11

### Added
- **bar**: Hovering the icons on either side of Omarchy's Indicators widget, or the gap between them, shows its inactive indicators, as on Omarchy's own bar

## 0.49.2 - 2026-10-11

### Fixed
- **bar**: Omarchy's Indicators widget takes no room on the bar while none of its indicators is active

## 0.49.1 - 2026-10-11

### Fixed
- **settings**: The wallpaper card in Settings › Wallpaper & style follows the wallpaper while it is open (#20)

## 0.49.0 - 2026-10-11

### Added
- **style**: Omacale's wallpaper and theme pickers open from every entry point (Settings, the `:` menu, the binds), and **From wallpaper** builds a whole Omarchy theme from your wallpaper with aether (#12)
- **colours**: The Omarchy palette matches Omarchy's own panels exactly, light or dark by Omarchy's rule; a custom seed is dropped on a theme switch unless you turn that off (#13)
- **colours**: Opt-in: Omarchy's own menus, popups and notifications in Omacale's Material colours (#14)
- **screens**: With several screens, each bar has its own edge or none, and the desktop clock, toasts and OSD can be kept to the screens you choose (#15)
- **display**: Settings › Display (Super+Ctrl+D): arrangement, resolution and scale, profiles, a display menu, brightness per screen, night light, workspaces per screen (#16)
- **taskbar**: One list for the whole bar, with Omarchy's own widgets in it, a chevron to tuck items behind, and joined pills (#17)

### Fixed
- **icons**: App icons show when the GTK icon theme isn't installed (#11)
- **install**: An upgrade checks the icon font too (#18)

## 0.48.1 - 2026-10-11

### Fixed
- **install**: Reselect the bar and honor --dev on upgrade

## 0.48.0 - 2026-10-11

### Added
- **bar**: Hide third-party widgets from the bar (#7)
- **bar**: Noctalia-style bar layout -- start/center/end sections, drag and drop in Settings › Taskbar › Layout (#8)
- **session**: Omarchy-ready session menu -- Super+Esc / power key, Lock, Screensaver, your own picture (#9)

## 0.45.7 - 2026-10-11

### Fixed
- **notifs**: Install the notification handover when popups are on

## 0.45.6 - 2026-10-11

### Fixed
- **launcher**: Keep the launcher out of its own screenshot

## 0.45.5 - 2026-10-11

### Fixed
- **visualiser**: Run cava whenever the bars are shown

## 0.45.4 - 2026-10-05

### Fixed
- **dashboard**: Only reuse the GPU name for the adapter it came from

## 0.45.3 - 2026-10-04

### Added
- **hypr**: Jelly windows on the drawers' spring

## 0.45.2 - 2026-10-04

### Fixed
- **bar**: Show web apps with the browser glyph, not the terminal

## 0.45.1 - 2026-10-04

### Fixed
- **lock**: Caelestia's unlock, drawn above the lock

## 0.45.0 - 2026-10-03

### Added
- **lock**: Play the unlock animation, mirrored from the opening

## 0.44.4 - 2026-10-03

### Fixed
- **overview**: Grow from its own centre, or slide out of its edge

## 0.44.3 - 2026-10-02

### Fixed
- **overview**: Settings' detach motion for the overview

## 0.44.2 - 2026-10-02

### Fixed
- **settings**: Caelestia's Nexus size, colours and detach motion

## 0.44.1 - 2026-10-02

### Fixed
- Own file dialog for the profile picture, not GTK's

## 0.44.0 - 2026-10-01

### Added
- Caelestia's OSD and toasts for every Omarchy OSD, with a hardened OSD handover

## 0.43.5 - 2026-10-01

### Fixed
- Load notification images from local files only

## 0.43.4 - 2026-10-01

### Fixed
- Draw notification bodies without fetching anything

## 0.43.3 - 2026-10-01

### Fixed
- Validate the server on new 802.1X Wi-Fi profiles

## 0.43.2 - 2026-10-01

### Fixed
- Never pass notification or file values through a shell

## 0.43.1 - 2026-10-01

### Fixed
- Move the plugin to the repository root

## 0.43.0 - 2026-10-01

### Added
- Size bar popouts to Caelestia's widths, list nearby Wi-Fi

## 0.42.0 - 2026-10-01

### Added
- Refine the whole UI against Caelestia, pixel by pixel

## 0.41.0 - 2026-09-30

### Added
- **drawers**: Caelestia's blob corner fill, jelly and bounce

## 0.40.0 - 2026-09-30

### Added
- **bar**: Setting to hide the clock entirely

## 0.39.1 - 2026-09-30

### Fixed
- **bar**: Hovering another tray icon shows that icon's menu

## 0.39.0 - 2026-09-29

### Added
- **launcher**: Clipboard rows in the style of Caelestia PR #1298, with a delete button each

## 0.38.7 - 2026-09-29

### Fixed
- **launcher**: Clipboard text preview keeps the same space below the text as above

## 0.38.6 - 2026-09-29

### Added
- **launcher**: Clipboard text preview is only as tall as its text, up to the launcher

## 0.38.5 - 2026-09-29

### Fixed
- **launcher**: Clipboard image preview is never taller than the launcher

## 0.38.4 - 2026-09-29

### Added
- **launcher**: Clipboard preview panel takes the image's aspect ratio

## 0.38.3 - 2026-09-29

### Fixed
- **launcher**: Clipboard preview on the panel's own surface, no inner background

## 0.38.2 - 2026-09-29

### Fixed
- **launcher**: Clipboard preview shows only the entry, no header, buttons or key hints

## 0.38.1 - 2026-09-29

### Added
- **launcher**: Clipboard preview in its own panel beside the launcher, as Caelestia PR #1298

## 0.38.0 - 2026-09-29

### Added
- **launcher**: Clipboard history as a launcher mode, >clipboard, backed by Omarchy's clipboard

## 0.37.1 - 2026-09-28

### Added
- **bar**: With a bottom bar, utilities on top and the notification sidebar under it

## 0.37.0 - 2026-09-28

### Added
- **bar**: Put the bar on any edge: left, right, top, bottom, or follow Omarchy

## 0.36.1 - 2026-09-28

### Fixed
- **bar**: Keep the frame and drawers when the bar is hidden or a window is maximized

## 0.35.12 - 2026-09-27

### Added
- **launcher,settings**: Omarchy-style scroll fade with the selection kept clear of it

## 0.35.11 - 2026-09-27

### Fixed
- **overview**: Hide the workspace number behind window previews

## 0.35.10 - 2026-09-27

### Fixed
- **settings**: Match Nexus nav colour, search gap and card header spacing

## 0.35.9 - 2026-09-27

### Fixed
- Snap centred drawers to whole pixels so faded lists stay sharp

## 0.35.8 - 2026-09-27

### Fixed
- **settings**: Frame the panel in the bar's surface colour

## 0.35.7 - 2026-09-27

### Fixed
- Keep the keyboard focus ring on its control's shape

## 0.35.6 - 2026-09-27

### Fixed
- Scale the settings panel with the UI scale, as the lock card is

## 0.35.5 - 2026-09-27

### Fixed
- Keep spacing, padding and icons on the pixel grid at fractional UI scales

## 0.35.4 - 2026-09-26

### Fixed
- Work on stable Omarchy 4.0.x

## 0.35.3 - 2026-09-26

### Added
- The clock's calendar icon gives way first on a short bar

## 0.35.2 - 2026-09-26

### Fixed
- The mouse wheel scrolls an overfull plugin pill and tray

## 0.35.1 - 2026-09-26

### Fixed
- Short screens keep the clock, status icons and power on the bar

## 0.35.0 - 2026-09-26

### Added
- Install.sh upgrades an existing install in place

## 0.34.6 - 2026-09-26

### Fixed
- Upgrading repairs a lock handover that failed to load

## 0.34.5 - 2026-09-26

### Fixed
- Lock screen loads on stable Omarchy 4.0.x

## 0.34.4 - 2026-09-26

### Fixed
- Lock handover loads on Omarchy before the OWE lock feed

## 0.34.3 - 2026-09-25

### Added
- **launcher**: Show both wallpapers when there are exactly two

## 0.34.2 - 2026-09-25

### Fixed
- The keep awake switch toggles keep awake again

## 0.34.1 - 2026-09-25

### Fixed
- Robust drawer keyboard navigation in the dashboard and sidebar

## 0.34.0 - 2026-09-25

### Added
- Hyprland gaps and window rounding follow the UI scale

## 0.33.1 - 2026-09-25

### Fixed
- A slightly larger active window title in the bar

## 0.33.0 - 2026-09-25

### Added
- A UI scale, following Omarchy's font size by default

## 0.32.1 - 2026-09-24

### Fixed
- A mouse nudge no longer takes the keyboard from a drawer mid-navigation

## 0.32.0 - 2026-09-24

### Added
- Keyboard control for the dashboard, sidebar, utilities and settings

## 0.31.0 - 2026-09-24

### Added
- Bar focus mode with keyboard tray menus

## 0.30.0 - 2026-09-24

### Added
- Key navigation inside every popout, with an M3 focus ring

## 0.29.0 - 2026-09-24

### Added
- Omarchy's panel hotkeys open Omacale popouts with the keyboard

## 0.28.1 - 2026-09-24

### Added
- Upstream-check drift report and tolerant notification reading

## 0.28.0 - 2026-09-24

### Added
- Handovers rebuild from Omarchy on update, with a health watchdog and automatic fallback

## 0.27.3 - 2026-09-24

### Fixed
- Lock screen draws video backgrounds as poster + live feed

## 0.27.2 - 2026-09-24

### Fixed
- Window shadow matches Omacale's frame shadow

## 0.27.1 - 2026-09-24

### Fixed
- Installer adds the Material Symbols icon font when missing

## 0.27.0 - 2026-09-24

### Added
- Pending Omarchy update status icon

## 0.26.1 - 2026-09-23

### Added
- Wider, adjustable gap for the detached overview

## 0.26.0 - 2026-09-23

### Added
- Detached option for the top/bottom overview

## 0.25.0 - 2026-09-23

### Added
- Overview position setting: top, middle or bottom

## 0.24.0 - 2026-09-23

### Added
- Desktop clock and audio visualiser on the wallpaper

## 0.23.0 - 2026-09-23

### Changed
- Build drawers on demand, as Caelestia does

## 0.22.2 - 2026-09-23

### Fixed
- Keep the recordings list in step with the folder

## 0.22.1 - 2026-09-23

### Fixed
- Show mic_off on the muted quick toggle

## 0.22.0 - 2026-09-23

### Added
- Window info panel

## 0.21.0 - 2026-09-23

### Added
- Launcher calculator

## 0.20.0 - 2026-09-23

### Added
- Keyboard layout status icon and popout

## 0.19.0 - 2026-09-23

### Added
- Wi-Fi password popout

## 0.18.0 - 2026-09-23

### Changed
- Stop polling for things nothing is looking at

## 0.17.0 - 2026-09-23

### Changed
- Lay omacale.bar out like Caelestia

## 0.16.3 - 2026-09-23

### Fixed
- Hide the apps Omarchy hides

## 0.16.2 - 2026-09-23

### Fixed
- Drop the active window title when a special is toggled away

## 0.16.1 - 2026-09-23

### Fixed
- Match the drawers' velocity, not just their curve

## 0.16.0 - 2026-09-23

### Added
- Give Hyprland windows the drawers' motion

## 0.15.2 - 2026-09-22

### Fixed
- **bar**: Stop hosted panels being cut off

## 0.15.1 - 2026-09-22

### Fixed
- **bar**: Keep a pinned widget in the bar when it paints nothing

## 0.15.0 - 2026-09-22

### Added
- **bar**: Manage a crowded bar

## 0.14.1 - 2026-09-22

### Added
- **launcher**: Fade the list's edges while it can scroll

## 0.14.0 - 2026-09-22

### Added
- **overview**: Layered window icon fallbacks

## 0.13.0 - 2026-09-22

### Added
- **settings**: Plugins page to manage Omarchy plugins

## 0.12.16 - 2026-09-22

### Fixed
- **bar**: Host many 3rd-party widgets robustly

## 0.12.15 - 2026-09-22

### Fixed
- **bar**: Size 3rd-party widgets like the status icons

## 0.12.14 - 2026-09-22

### Added
- Restate o.rebind helper in keybinds.lua

## 0.12.4 - 2026-09-21

### Added
- Apply concentric corner radii to overview workspace and window cards

## 0.12.3 - 2026-09-21

### Added
- Align overview workspace card and window preview border radii

## 0.12.0 - 2026-09-20

### Added
- Walk the Omarchy menu in the launcher with ":"

## Before 0.12.0 - 2026-09-19

### Added
- The first port of Caelestia to Omarchy: the shader-drawn frame and drawers, the bar, dashboard, launcher, sidebar, quick toggles, network and Bluetooth settings, and the Settings app.
