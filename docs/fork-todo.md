# Porting the fork: what is left

State at 0.71.0 (2026-12-25). The fork is `shell/caelestia_fork_vacuited` (paths below are inside it).
Items come from comparing file names and sizes, so read the fork's code before starting one. Tick as you go.

Already ported: notch (clock, focus timer, media), focus timer and study ledger, Notes and Focus tabs,
desktop widgets, clock styles, clock dragging, desktop lyrics.

## Rework what Omacale already has (the largest job, one area at a time)

- [x] Islands layout for the bar and drawers: `modules/bar/`, `modules/drawers/`, `plugin/src/Caelestia/Config/barconfig.hpp`
- [x] Bar entries and popouts: `modules/bar/`
- [x] Dashboard: `modules/dashboard/`
- [x] Launcher: `modules/launcher/`
- [x] Crash when the launcher opens right after a start: the test session only. It inherited `QT_QPA_PLATFORMTHEME=qtengine`, which loads KIconThemes, whose loader is used from the main and the image loader thread at once. `omarchy-launch-shell` blanks that variable, and the testbed scripts now do too (12 of 12 cold starts clean)
- [x] Sidebar and notifications: only the dinosaur game was wanted (decided 2026-12-25); the cards, popups and gestures stay as they are
- [ ] Utilities, toasts, OSD: `modules/utilities/`, `modules/osd/`
- [ ] Lock screen: `modules/lock/`
- [ ] Window info: `modules/windowinfo/`
- [ ] Notch: compare the rest of `modules/notch/` with ours
- [ ] Settings pages: `modules/nexus/`

## New features

Launcher and power menu (self-contained, used daily):
- [ ] Keybinding list: `modules/launcher/KeybindsList.qml`, `services/Keybinds.qml`
- [ ] Window switcher: `modules/launcher/WindowSwitcherList.qml`, `services/Windows.qml`
- [ ] Animations list: `modules/launcher/AnimationsList.qml`, `services/Animations.qml`
- [x] Emoji picker: `>emoji ` (without Nerd Font glyphs: Omarchy has no list of them). Colour scheme list: still to compare
- [x] Radial power dial: `modules/session/PowerDial.qml`, `PowerView.qml`, `Dial.js`

Bar:
- [x] Focus timer item: `modules/bar/components/Pomodoro.qml` (no popout: middle-click opens the Focus tab)
- [x] "Hide from tray" in the tray menu
- [x] Side panels pinned left or right: `sidebar.position`
- [ ] Taskbar and notch studio, editing the bar on the bar itself: `modules/background/edit/`, `modules/bar/` (about 10,000 lines; Settings › Taskbar › Layout already drags items between sections)
- [ ] The notch as a bar item: `modules/bar/components/NotchEntry.qml`, `popouts/NotchPopout.qml`
- [ ] Dock (621 lines): `modules/bar/components/Dock.qml`
- [ ] GitHub activity: `GithubActivity.qml`, `GithubStore.qml` (asks GitHub, check how it signs in)
- [ ] Spotify item: `Spotify.qml`

Dashboard tabs:
- [ ] Terminal: `modules/dashboard/TerminalTab.qml`
- [ ] Wallhaven wallpapers (1,200 lines, online service): `WallhavenTab.qml`, `services/WallhavenSearcher.qml`
- [ ] Hardware: `HardwareTab.qml` (drop the HP Victus controls)

Other:
- [ ] News panel: `modules/sidebar/News.qml` (check where it fetches from)
- [ ] Quick Share, files to and from phones: `services/QuickShare.qml`, `services/quickshare/`, `modules/utilities/`
- [ ] Focus: app limits, distraction list, pause on sleep
- [ ] Bluetooth auto-reconnect: `modules/BluetoothReconnect.qml` (small)
- [ ] Picture-in-picture manager: `services/PipManager.qml`
- [ ] Shimeji desktop mascots: `modules/shimeji/`
- [ ] Capture and region-select overlays: `modules/overlays/` (check what Omarchy already does first)

## Small follow-ups

- [ ] Lyrics: clean up YouTube titles when lrclib finds nothing (cut at `|` or `:`, drop "Video Song", "8K"; only accept a result of nearly the same length)
- [ ] Push `dev` (omacale) and `main` (dotfiles) when ready

## Probably skip

AI sidebar (`modules/sidebar/ai/`, `services/Ai*.qml`): left out, decided 2026-12-25.

Video profile pictures (Caelestia 2.7.0): `~/.face` is shared with the login screen, which can't show one.
Region picker and annotations (2.7.0): Omarchy's screenshot tool has the job.

Updates, password prompt (polkit), wallpaper engine, HP Victus controls, the fork's CLI: Omarchy has the job
or cannot back it (see `CLAUDE.md`, rule 2). Word-by-word karaoke lyrics are now ported (`scripts/lyrics.py` using `lyrics-api.boidu.dev`, LyricsPlus, and `lrclib.net`).

## How to do one item

1. Read `CLAUDE.md` and the fork's files for the item.
2. Have `agy` implement it in its own copy (`~/.local/share/omacale-testbed/agy/`); briefs are in `testbed/briefs/`.
   Never use `--dangerously-skip-permissions`. On a usage limit: `omarchy agent account use agy next`.
3. Review the whole diff, then run `for t in tests/*.js; do node $t; done`.
4. Test in the isolated session: `W=<scene>.qml bash runw.sh` in `~/.local/share/omacale-testbed`.
5. Restart the shell, try it, and only then bump the version (`manifest.json`, `Bar.qml`, `scripts/omacale`,
   `CHANGELOG.md`) and commit.

To continue with Claude: "read shell/omacale/docs/fork-todo.md and do <item>".
