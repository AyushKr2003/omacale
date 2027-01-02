<div align="center">

<img src="docs/readme/hero.webp" width="880" alt="Omacale, a desktop shell for Omarchy. Caelestia is the look, Omarchy is the engine.">

<a href="#features"><img src="docs/readme/tab-features.webp" width="132" alt="Features"></a>
<a href="#install"><img src="docs/readme/tab-install.webp" width="132" alt="Install"></a>
<a href="#usage"><img src="docs/readme/tab-usage.webp" width="132" alt="Usage"></a>
<a href="#privacy"><img src="docs/readme/tab-privacy.webp" width="132" alt="Privacy"></a>
<a href="#omarchy"><img src="docs/readme/tab-omarchy.webp" width="132" alt="Omarchy"></a>
<a href="#credits"><img src="docs/readme/tab-credits.webp" width="132" alt="Credits"></a>

</div>

A [Caelestia](https://github.com/caelestia-dots/shell)-style desktop shell for [Omarchy](https://omarchy.org). It is one Omarchy bar plugin (`omacale.bar`) that runs inside Omarchy's own shell, with no daemon and no build step.

<div align="center">

![Omacale on the desktop: bar, notch, widgets, clock, lyrics and visualiser](preview.webp)

<sub>Theme: <a href="https://github.com/AyushKr2003/omarchy-thought-theme">Thought</a></sub>

</div>

<a id="features"></a>

## <img src="docs/readme/mark-features.webp" width="36" align="top" alt=""> Features

Everything is set in the Settings app and applies live. Features marked ○ are off until you turn them on.

<img src="docs/readme/card-look.webp" width="880" alt="Look. Tune the whole shell live, one theme at a time.">

- **Colours**: Material 3 from the Omarchy theme or the wallpaper, or the theme's own colours, tuned per theme
- **Islands** ○: No screen frame: the bar, notch and drawers float. The bar can be one piece, sections or a pill per widget
- **Glass** ○: Frosted frame and drawers
- **Winter** ○: Icy colours, falling snowflakes and snow on the bar (Settings › Presets)
- **Liquid motion** ○: Springy drawers with liquid necks, and presets
- **Pickers**: Wallpaper and theme carousels, and a theme made from the wallpaper (via aether)
- **UI scale**: Follows Omarchy's font size, or your own

<img src="docs/readme/card-bar.webp" width="880" alt="Bar and launcher. On any edge of any screen, with a notch for what's playing.">

- **Bar**: Workspaces, active window, tray, clock, focus timer, status icons and popouts. Any edge, set per screen; drag items to the start, centre or end
- **Notch**: The playing track and focus timer with their buttons, and an optional clock
- **Taskbar apps** ○: Pinned apps, groups and folders, with per-app menus ([guide](docs/taskbar-apps.md))
- **Launcher**: Apps, `>calc`, `>clipboard`, `>emoji`, `>wallpaper`, `>theme`, and `:` for the Omarchy menu
- **Plugins**: Hosts Omarchy and third-party bar widgets

<img src="docs/readme/card-dashboard.webp" width="880" alt="Dashboard and panels. Music, weather, notes and study time in one drawer.">

- **Dashboard**: Weather, calendar, resources, and media with lyrics
- **Focus timer**: Study sessions and breaks, with time per subject and a streak
- **Focus tab** ○: Study history, daily goal, countdowns and screen time
- **Notes tab** ○: Markdown notes, to-dos and daily habits
- **Notifications**: Toasts slide out of the frame and float above fullscreen windows. Toggle **Attach to frame** under Settings › Services › Notifications. The sidebar keeps your history.
- **Overview**: Workspaces with live previews and drag-and-drop
- **Session menu**: A side drawer, or a full-screen radial power dial ○. Custom commands, lock and screensaver

<img src="docs/readme/card-desktop.webp" width="880" alt="Desktop. Widgets, clocks and lyrics on the wallpaper itself.">

- **Widgets** ○: Weather, timer, calendar, battery, countdown, resources, media, to-dos, notes, user card, At a glance, images, stickers and text. Move and resize them in place
- **Clock** ○: Classic, cookie, pixel, stacked or smooth
- **Lyrics** ○: Synced to the song, line by line or word by word
- **Visualiser** ○: Aurora, bars, wave, dots or glow

<img src="docs/readme/card-system.webp" width="880" alt="System. Displays, the lock screen, and volume and brightness.">

- **Displays**: Arrangement, resolution, scale, rotation and mirroring (via hyprmoncfg), with a keep-or-revert prompt. Profiles, per-screen brightness, night light and workspace placement
- **Lock screen** ○: Caelestia's view on Omarchy's lock
- **OSD and toasts**: Volume and brightness sliders. Toasts for do not disturb, game mode, charger and audio devices

<details>
<summary><b>Where to turn on each ○ feature</b></summary>

<br>

| Feature | In Settings |
|---|---|
| Islands | Wallpaper & style |
| Glass, liquid motion | Shell Tokens › Glass, Shell Tokens › Motion |
| Taskbar apps | Panels › Taskbar › Apps |
| Focus and Notes tabs | Panels › Dashboard |
| Radial power dial | Panels › Session |
| Widgets, clock, lyrics, visualiser | Background elements |
| Word-by-word lyrics | Services › Lyrics backend › Auto |
| Lock screen | Panels › Lock screen, or `./install.sh --lock-screen` |

</details>

<a id="install"></a>

## <img src="docs/readme/mark-install.webp" width="36" align="top" alt=""> Install

**You need** Omarchy with its shell running, and `jq`. The installer adds the Material Symbols Rounded font. `cava` is optional, for the visualiser.

```bash
git clone https://github.com/AyushKr2003/omacale.git
cd omacale
./install.sh
```

To update, run `git pull && ./install.sh`. Your settings are kept.

To remove it, run `./uninstall.sh`, which restores your previous bar. Don't use `omarchy plugin remove`.

### Optional setup

- **Keybinds**: copy them from Settings › Hyprland › Keybinds, or paste [`keybinds.lua`](keybinds.lua) into `~/.config/hypr/bindings.lua`.
- **Toasts and OSD**: the installer asks, and they are on by default (`--osd` / `--no-osd`).
- **Lock screen**: add it with `--lock-screen`. If you already use a replacement lock screen, switch back to `omarchy.lock` first so Omarchy can restore it on removal. Run `scripts/lock-screen status` to check for conflicts and see whether Omacale recognizes your lock service.
- **Window styling**: add this to `~/.config/hypr/looknfeel.lua`:

  ```lua
  pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/omacale.bar/omacale.lua")
  ```

### Manage the install

| Command | What it does |
|---|---|
| `scripts/omacale switch` | Switches between Omarchy's bar and Omacale. Name one (`omarchy` / `omacale`) or toggle; both keep their settings |
| `scripts/omacale status` | Shows what is installed |
| `scripts/omacale doctor` | Checks the installation |
| `scripts/omacale install --dry-run` | Previews an install |

<a id="usage"></a>

## <img src="docs/readme/mark-usage.webp" width="36" align="top" alt=""> Usage

### Shortcuts

| Key | Opens |
|---|---|
| <kbd>SUPER</kbd> + <kbd>A</kbd> | Launcher |
| <kbd>SUPER</kbd> + <kbd>D</kbd> | Dashboard |
| <kbd>SUPER</kbd> + <kbd>N</kbd> | Notifications sidebar |
| <kbd>SUPER</kbd> + <kbd>U</kbd> | Quick toggles |
| <kbd>SUPER</kbd> + <kbd>TAB</kbd> | Workspace overview |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>I</kbd> | Settings |
| <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>ESCAPE</kbd> | Session menu |
| <kbd>SUPER</kbd> + <kbd>CTRL</kbd> + <kbd>W</kbd> / <kbd>B</kbd> / <kbd>P</kbd> / <kbd>A</kbd> | Network / Bluetooth / Power / Audio |
| <kbd>SUPER</kbd> + <kbd>CTRL</kbd> + <kbd>0</kbd> | Bar focus |
| <kbd>SUPER</kbd> + <kbd>CTRL</kbd> + <kbd>1..9</kbd> | Third-party bar widgets |

### Inside a panel

| Key | Action |
|---|---|
| <kbd>h</kbd> <kbd>j</kbd> <kbd>k</kbd> <kbd>l</kbd> / arrows | Move |
| <kbd>Enter</kbd> / <kbd>Space</kbd> | Activate |
| <kbd>Tab</kbd> / <kbd>Shift</kbd> + <kbd>Tab</kbd> | Next / previous |
| <kbd>x</kbd> | Remove |
| <kbd>Escape</kbd> | Close / back |

<details>
<summary><b>Extra keys for each panel</b></summary>

<br>

| Panel | Keys |
|---|---|
| Bar focus | `1..9` workspace; `Menu` / `Shift + F10` tray menu |
| Tray menu | `→` submenu, `←` back |
| Network | `r` rescan |
| Audio | `m` mute; `←` / `→` volume |
| Dashboard | `1..4` tab; `n` / `p` track |
| Sidebar | `d` do not disturb, `Shift + X` clear all |
| Settings | Type to search on open, `Enter` / `↓` move to results, `/` return to search, `Backspace` go back when the field is empty |
| Launcher `:` | `Enter` / `→` open, `Backspace` / `←` back |
| Launcher `>clipboard` | `Enter` paste, `Shift + Enter` copy, `Alt + Enter` open, `Delete` remove, `Shift + Delete` clear, `Tab` / `Alt + 1..4` filter |
| Launcher `>emoji` | Arrows move, `Enter` insert, `Shift + Enter` copy, `Ctrl + F` favourite, `Ctrl + T` skin tone, `Tab` / `Alt + 1..9` category |

</details>

<details>
<summary><b>Command line</b></summary>

<br>

```bash
omarchy-shell omacale <launcher|dashboard|sidebar|utilities|overview|session|settings|close>
omarchy-shell omacale <wallpapers|themes|menu|clipboard|emoji|windowInfo|barFocus>
omarchy-shell omacale dashboardTab <dashboard|media|performance|weather|focus|notes>
omarchy-shell omacale settingsPage <page>
omarchy-shell omacale widgets edit|done|toggle
omarchy-shell omacale popout <network|bluetooth|audio|battery|kblayout|lockstatus|update|activewindow|notifications|peripheralbattery>
omarchy-shell omacale taskbarAppsStatus  # enabled state, app/pin counts and screen readiness
omarchy-shell omacale scale <omarchy|0.5-2|50%-200%>
omarchy-shell omacale toast <info|success|warning|error> <title> <message> <icon>
```

</details>

<a id="privacy"></a>

## <img src="docs/readme/mark-privacy.webp" width="36" align="top" alt=""> Privacy

**Stays on this computer**, in `~/.local/state/omacale/`:

| Data | Kept when | File |
|---|---|---|
| App launch counts | "Rank by use" is on (off by default) | `appusage.json` |
| Time each app has focus, for 30 days | The Focus tab is on. To stop only this: Settings › Panels › Focus timer | `screentime.json` |

**Sent out for lyrics:**

| Lyrics backend | Asks |
|---|---|
| LRCLIB only (default) | `lrclib.net` |
| Auto (word by word) | Also `lyrics-api.boidu.dev` and the LyricsPlus mirrors `lyricsplus.prjktla.my.id` and `lyricsplus.binimum.org`. They are sent the title, artist, album and length of what is playing |

**Sent out for weather:** the forecast comes from Open-Meteo. With no city set in Settings › Language & region, `ipinfo.io` finds your location from your IP address.

<a id="omarchy"></a>

## <img src="docs/readme/mark-omarchy.webp" width="36" align="top" alt=""> Omarchy

Omarchy does the work, and Omacale draws it.

| | Omarchy keeps | Omacale draws |
|---|---|---|
| **Notifications** | The daemon and history | The toasts. If Omacale isn't the bar, Omarchy's toasts come back |
| **Lock screen** | The lock and PAM | The view. It is opt-in because the view sees the password you type |
| **OSD** | The keys and brightness | The sliders. Omarchy's OSD shows over fullscreen windows |

The UI scale follows `shell.toml` (`[font] base-size` and `[spacing] scale`). After `omarchy update`, Omacale rebuilds its copies of these parts, and restores Omarchy's original if one breaks.

<details>
<summary><b>Manage these by hand</b></summary>

<br>

```bash
scripts/notif-popups <status|install|remove|health>
scripts/lock-screen  <status|install|remove|health>
scripts/osd-handover <status|install|remove|health>
```

</details>

### Limitations

- Fullscreen windows hide Omacale's OSD and status toasts.
- There are no battery, VPN or keyboard-layout toasts.
- Notifications have their default action only, with no inline reply.
- The lock screen's blur falls back to the wallpaper when there is no snapshot.
- Liquid motion has no refraction, because Quickshell can't see behind its window.

<a id="development"></a>

## <img src="docs/readme/mark-development.webp" width="36" align="top" alt=""> Development

```bash
./scripts/omacale install --dev   # symlink the repo, to edit it live
bash tests/test-restore.sh        # main test suite
scripts/upstream-check            # Omarchy changes since last verified
```

[`CLAUDE.md`](CLAUDE.md) covers the architecture and [`CHANGELOG.md`](CHANGELOG.md) lists the changes.

<details>
<summary><b>All tests</b></summary>

<br>

```bash
bash tests/test-restore.sh             # test suite
bash tests/test-shell-toml.sh          # shell.toml colours
node tests/test-layout.js              # bar layout
node tests/test-taskbar-apps.js        # pin, group and window models
node tests/test-binds.js               # keybinds parser
node tests/test-theme-mode.js          # light/dark rule
node tests/test-screens.js             # per-screen rules
python3 tests/test-taskbar-ui.py       # Qt UI with mock host services
python3 tests/test-taskbar-quit.py     # quit helper with disposable processes
python3 tests/test-taskbar-preview.py  # deployment and recovery
```

</details>

<a id="credits"></a>

## <img src="docs/readme/mark-credits.webp" width="36" align="top" alt=""> Credits

| Project | What Omacale uses |
|---|---|
| [caelestia-dots/shell](https://github.com/caelestia-dots/shell) | UI and shaders (GPL-3.0) |
| [vacuited/shell](https://github.com/vacuited/shell), a Caelestia fork | Notch, islands, desktop widgets, lyrics, Focus and Notes tabs, power dial (GPL-3.0) |
| [Vitreus](https://github.com/natepayn3/Vitreus) (MIT), [pleamar](https://github.com/k4ditano/pleamar) | Liquid motion |
| [omarchy-overview](https://github.com/AyushKr2003/omarchy-overview), [quickshell-overview](https://github.com/Shanu-Kumawat/quickshell-overview) | Workspace overview |
| Google Sans Flex, Rubik, Titan One | Fonts (OFL) |

## License

[GPL-3.0](LICENSE). Some files keep their own licenses (AGPL-3.0, MIT, BSD-3-Clause); see [THIRD_PARTY.md](THIRD_PARTY.md). The pictures here are drawn by [`docs/readme/build.py`](docs/readme/build.py).

<img src="docs/readme/footer.webp" width="880" alt="">
