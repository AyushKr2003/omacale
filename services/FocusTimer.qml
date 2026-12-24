pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core/FocusMath.js" as M
import ".."

// The fork's services/FocusTimer.qml: focus sessions with short and long
// breaks, or a stopwatch. It lives with the shell, survives a restart
// (focus_session.json) and adds every focused second to FocusLedger.
//
// Two things differ. The chimes are the system sound theme's, not the
// fork's own files. And do not disturb is only handed back if the timer was
// what turned it on.
QtObject {
  id: root

  readonly property var cfg: Config.o.focus
  readonly property int focusMins: clamp(cfg.focusMins, 5, 180)
  readonly property int shortBreakMins: clamp(cfg.shortBreakMins, 1, 60)
  readonly property int longBreakMins: clamp(cfg.longBreakMins, 5, 180)
  readonly property int cyclesBeforeLongBreak: clamp(cfg.cyclesBeforeLongBreak, 2, 8)
  readonly property var subjects: M.subjects(cfg.subjects)

  property string mode: "timer"        // timer | stopwatch
  property string phase: "focus"       // focus | shortBreak | longBreak
  property string subject: ""          // "" is no subject
  property int remaining: 0
  property int elapsed: 0
  property int phaseTotal: 0           // with the 5 minute extensions
  property int phaseTickSecs: 0        // really spent in this phase
  property int cycleCount: 0           // sessions since the last long break
  property bool running: false
  property bool active: false          // a session is under way, paused or not
  property bool dndEngaged: false
  property bool restored: false

  readonly property bool stopwatch: mode === "stopwatch" && phase === "focus"
  readonly property int baseSecs: (phase === "shortBreak" ? shortBreakMins : phase === "longBreak" ? longBreakMins : focusMins) * 60
  readonly property real progress: stopwatch ? (elapsed % (focusMins * 60)) / (focusMins * 60)
    : phaseTotal > 0 ? clamp(1 - remaining / phaseTotal, 0, 1) : 0
  readonly property string display: M.clock(stopwatch ? elapsed : remaining)
  readonly property bool canSwitchMode: !running && phaseTickSecs === 0
  readonly property string phaseLabel: {
    const fresh = canSwitchMode
    if (phase !== "focus") {
      const name = phase === "longBreak" ? "Big break" : "Short break"
      return running ? name : fresh ? name + " ready" : "Break paused"
    }
    return mode === "stopwatch" ? (running ? "Flowing" : fresh ? "Ready to flow" : "Flow paused")
      : running ? "Focusing" : fresh ? "Ready to focus" : "Focus paused"
  }
  readonly property string phaseIcon: phase === "focus" ? "timer" : "coffee"

  // Started, paused, or on to another phase.
  signal phaseEvent()

  function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

  function enterPhase(p, run) {
    phase = p
    phaseTickSecs = 0
    elapsed = 0
    phaseTotal = baseSecs
    remaining = baseSecs
    running = run
    if (run) active = true
    changed()
    phaseEvent()
  }
  // Half a session or more counts as one.
  function creditFocus() {
    if (phaseTickSecs < focusMins * 30) return
    cycleCount++
    FocusLedger.add(subject, 0, 1)
  }
  function leavePhase(run) {
    if (phase === "focus") {
      creditFocus()
      enterPhase(M.nextBreak(cycleCount, cyclesBeforeLongBreak), run)
    } else {
      if (phase === "longBreak") cycleCount = 0
      enterPhase("focus", run)
    }
  }
  function completePhase() {
    const study = phase === "focus"
    if (cfg.chime)
      Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/" + (study ? "complete" : "message-new-instant") + ".oga"])
    if (study) Toaster.toast("Study session complete", "Time for a break", "task_alt", Toaster.success)
    else Toaster.toast("Break finished", "Ready for your next focus session", "timer")
    leavePhase(cfg.autoPlay)
  }

  function toggle() {
    running = !running
    if (running) active = true
    changed()
    phaseEvent()
  }
  // Picked by hand: it waits to be started.
  function setPhase(p) {
    if (p === phase) return
    if (phase === "focus") creditFocus()
    else if (phase === "longBreak") cycleCount = 0
    enterPhase(p, false)
  }
  function applyPreset(focus, rest) {
    if (active) return
    Config.set("focus.focusMins", focus)
    Config.set("focus.shortBreakMins", rest)
    mode = "timer"
    reset()
  }
  function skip() { if (active) leavePhase(true) }
  function reset() {
    running = false
    active = false
    cycleCount = 0
    phase = "focus"
    phaseTickSecs = 0
    elapsed = 0
    syncIdle()
    changed()
  }
  function extend(mins) {
    if (!active || stopwatch) return
    const next = Math.min(36000, Math.max(60, remaining + mins * 60))
    phaseTotal = Math.max(next, phaseTotal + next - remaining)
    remaining = next
    save()
  }
  function setMode(m) {
    if (!canSwitchMode || (m !== "timer" && m !== "stopwatch")) return
    if (m === "stopwatch") phase = "focus"
    mode = m
    syncIdle()
    save()
  }
  // Again picks none; a name that isn't in the list is ignored.
  function setSubject(name) {
    if (name !== "" && subjects.indexOf(name) < 0) return
    subject = subject === name ? "" : name
    save()
  }
  function cycleSubject() {
    const list = subjects.concat([""])
    if (list.length < 2) return
    subject = list[(list.indexOf(subject) + 1) % list.length]
    save()
  }
  onSubjectsChanged: if (restored && subject !== "" && subjects.indexOf(subject) < 0) subject = ""

  // A changed length applies to a phase that hasn't begun.
  function syncIdle() {
    if (running || phaseTickSecs > 0) return
    phaseTotal = baseSecs
    remaining = baseSecs
  }
  onBaseSecsChanged: syncIdle()
  Component.onCompleted: syncIdle()
  Component.onDestruction: { save(); FocusLedger.flush() }

  function changed() {
    dndSync.restart()
    FocusLedger.flush()
    save()
  }

  property Timer ticker: Timer {
    interval: 1000
    repeat: true
    running: root.running
    onTriggered: {
      if (root.stopwatch) root.elapsed++
      else root.remaining--
      root.phaseTickSecs++
      if (root.phase === "focus") FocusLedger.add(root.subject, 1)
      if (!root.stopwatch && root.remaining <= 0) root.completePhase()
    }
  }
  property Timer saver: Timer {
    interval: 30000
    repeat: true
    running: root.running
    onTriggered: { root.save(); FocusLedger.flush() }
  }

  // Omarchy only has a toggle for do not disturb, and its new state takes a
  // moment to come back; so it is settled a beat after the timer, against
  // what is really set by then.
  readonly property bool wantDnd: cfg.autoDnd && running && phase === "focus"
  onWantDndChanged: dndSync.restart()
  property Timer dndSync: Timer {
    interval: 1500
    onTriggered: {
      if (root.wantDnd === root.dndEngaged) return
      if (root.wantDnd) {
        if (NotifService.dnd) return
        root.dndEngaged = true
        NotifService.toggleDnd()
      } else {
        root.dndEngaged = false
        if (NotifService.dnd) NotifService.toggleDnd()
      }
      root.save()
    }
  }

  // -------------------------------------------------- across a restart
  function save() {
    if (!restored) return
    file.setText(JSON.stringify({
      version: 1, sessionActive: active, running: running, mode: mode, phase: phase, remaining: remaining, elapsed: elapsed,
      phaseTotal: phaseTotal, phaseTickSecs: phaseTickSecs, cycleCount: cycleCount, subject: subject, dndEngaged: dndEngaged, savedAt: Date.now()
    }, null, 2))
  }
  // Waits for the settings: the subjects are checked against them.
  function restore(raw) {
    if (restored) return
    restored = true
    dndEngaged = M.heldDnd(raw)
    const s = active ? null : M.restored(raw, new Date())
    if (s) {
      mode = s.mode
      phase = s.phase
      phaseTickSecs = s.phaseTickSecs
      remaining = s.remaining
      elapsed = s.elapsed
      phaseTotal = s.phaseTotal
      cycleCount = s.cycleCount
      subject = subjects.indexOf(s.subject) >= 0 ? s.subject : ""
      active = true
      running = s.running
    }
    dndSync.restart()
  }
  property FileView file: FileView {
    // FocusLedger makes the directory.
    path: FocusLedger.ready && Config.loaded ? FocusLedger.dir + "/focus_session.json" : ""
    atomicWrites: true
    printErrors: false
    onLoaded: root.restore(text())
    onLoadFailed: if (path !== "") root.restore("")
  }

  function status() {
    return JSON.stringify({ phase: phase, mode: mode, active: active, running: running, display: display, remaining: remaining, elapsed: elapsed,
      subject: subject, cycleCount: cycleCount, todaySecs: FocusLedger.todaySecs, todaySessions: FocusLedger.todaySessions, streak: FocusLedger.streak })
  }
}
