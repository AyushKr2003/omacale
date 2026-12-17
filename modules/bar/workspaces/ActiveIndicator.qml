import QtQuick
import QtQuick.Effects
import "../../.."

// Caelestia modules/bar/components/workspaces/ActiveIndicator.qml: a pill that
// slides between workspaces with a trailing edge. Its content is `list`
// recoloured, so the icons under it read as onPrimary (onTertiary for the
// special workspaces).
Rectangle {
  id: root

  required property Item list   // the workspace column (row, on a top or bottom bar); `target` is one of its children
  property bool vertical: true
  property Item target
  property bool trail: Config.o.bar.workspaces.activeTrail
  property alias contentColour: colouriser.colorizationColor
  property real start: 0
  property real end: 0

  function run() {
    if (!target) return
    // Head for where the cell settles (targetPos/targetLen), not where it is
    // mid-animation: chasing the animating geometry restarts the animation
    // every frame and the pill lags half a second behind.
    const settled = target.targetPos !== undefined
    const s = settled ? target.targetPos : (vertical ? target.y : target.x)
    const e = s + (settled ? target.targetLen : (vertical ? target.height : target.width))
    const up = s < start
    const lead = Tk.durations.defaultSpatial, trailing = lead * (trail ? 1.5 : 1)
    sA.stop(); eA.stop()
    sA.to = s; eA.to = e
    sA.duration = up ? lead : trailing
    eA.duration = up ? trailing : lead
    sA.start(); eA.start()
  }
  onTargetChanged: run()
  Connections {
    target: root.target
    ignoreUnknownSignals: true
    function onTargetPosChanged() { root.run() }
    function onTargetLenChanged() { root.run() }
  }
  Component.onCompleted: run()

  NumberAnimation { id: sA; target: root; property: "start"; easing.type: Easing.BezierSpline; easing.bezierCurve: Tk.curves.defaultSpatial }
  NumberAnimation { id: eA; target: root; property: "end"; easing.type: Easing.BezierSpline; easing.bezierCurve: Tk.curves.defaultSpatial }

  x: vertical ? list.x : list.x + start
  y: vertical ? list.y + start : list.y
  width: vertical ? list.width : Math.max(0, end - start)
  height: vertical ? Math.max(0, end - start) : list.height
  radius: (vertical ? list.width : list.height) / 2
  color: Colours.m3primary
  clip: true

  MultiEffect {
    id: colouriser
    x: root.vertical ? 0 : -root.start
    y: root.vertical ? -root.start : 0
    width: root.list.width
    height: root.list.height
    // The list itself, not an inline `ShaderEffectSource { sourceItem: list }`.
    // A ShaderEffectSource with no parent item refs its sourceItem's window
    // and never gives it back (Qt 6.12 setSourceItem), so when a screen goes
    // away (resume, unplug) and the bar's window is destroyed, the cells keep
    // pointing at it and the next shape morph there crashes the shell.
    // MultiEffect builds its own source, parented under it, from a plain item.
    source: root.list
    colorization: 1
    colorizationColor: Colours.m3onPrimary
    Behavior on colorizationColor { CAnim {} }
    brightness: 1 - Colours.m3onSurface.hslLightness
  }
}
