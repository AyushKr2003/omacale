import QtQuick
import "../../.."

// Fork dash/MediaShapes.qml: a material shape that morphs, turns and pulses
// with the music. Bass comes from Sys.visValues (cava); without cava or with
// the visualiser off, it steps at 120 bpm.
Item {
  id: root

  property bool active: false
  readonly property bool live: active && visible && !GameMode.enabled
  readonly property bool wantVis: live && Config.o.dashboard.visualiser
  readonly property bool hasVis: Config.o.dashboard.visualiser && !Sys.cavaMissing

  readonly property var shapeTiers: ["circle", "cookie4", "cookie6", "cookie7", "cookie9", "cookie12"]
  readonly property var colorPool: [
    Colours.m3primary,
    Colours.m3secondary,
    Colours.m3tertiary,
    Colours.m3primaryContainer,
    Colours.m3secondaryContainer,
    Colours.m3tertiaryContainer
  ]

  property int _step: 0
  property int _colorIdx: 0
  property real _lastBass: 0
  property double _lastBeat: 0

  onWantVisChanged: Sys.visualiserWanted += wantVis ? 1 : -1
  Component.onDestruction: if (wantVis) Sys.visualiserWanted -= 1
  onLiveChanged: if (!live) pulse.stop()

  function morph(bass) {
    if (!root.live) return
    let tier
    if (bass >= 0) {
      tier = Math.min(shapeTiers.length - 1, Math.max(0, Math.floor(Math.min(1, bass * 1.3) * shapeTiers.length)))
    } else {
      _step = (_step + 1) % shapeTiers.length
      tier = _step
    }
    shape.shape = shapeTiers[tier]
    // Never the same colour twice running.
    _colorIdx = (_colorIdx + 1 + Math.floor(Math.random() * (colorPool.length - 1))) % colorPool.length
    shape.rotation = Math.random() * 360
    root._lastBeat = Date.now()
    pulse.restart()
    stepper.restart()
  }

  function currentBass() {
    const v = Sys.visValues
    if (!v || v.length <= 2) return -1
    return (v[0] + v[1] + v[2]) / 3
  }

  Connections {
    target: Sys
    enabled: root.live && root.hasVis
    function onVisValuesChanged() {
      const bass = root.currentBass()
      if (bass < 0) return
      const now = Date.now()
      if (bass > 0.45 && bass - root._lastBass > 0.12 && now - root._lastBeat > 320)
        root.morph(bass)
      root._lastBass = bass
    }
  }

  // The beat drives it; without one (no cava, a quiet passage) the timer does.
  Timer {
    id: stepper
    running: root.live
    interval: root.hasVis ? 2000 : 500
    repeat: true
    onTriggered: root.morph(root.hasVis ? root.currentBass() : -1)
  }

  MShape {
    id: shape
    anchors.centerIn: parent
    implicitSize: Math.min(parent.width, parent.height) * 0.8
    shape: root.shapeTiers[0]
    color: Config.o.dashboard.mediaShapeColours ? root.colorPool[root._colorIdx] : Colours.m3primary
    Behavior on color { CAnim {} }
    Behavior on rotation { Anim { type: "fastSpatial" } }
    SequentialAnimation on scale {
      id: pulse
      running: false
      Anim { to: 1.15; type: "fastEffects" }
      Anim { to: 1.0; type: "effects" }
    }
  }
}
