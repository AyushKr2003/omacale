import QtQuick
import "../.."
import "../../core/VisualiserModel.js" as VM

// The fork's VisualiserView (plugin/src/Caelestia/Components/visualiserview.cpp):
// one quad drawn by the style's own shader, over a strip of bar data. The
// fork's C++ fills that strip as an image; here shaders/visualiser_data.frag
// draws it, one pixel per bar.
Item {
  id: root

  property var values: []
  property bool running: false
  // Settings' preview: a low band, so taller in it and finer, and moving by
  // itself while nothing plays.
  property bool preview: false
  readonly property real heightScale: VM.clamp(preview ? cfg.heightScale * 1.4 : cfg.heightScale, 0.1, 0.8)
  readonly property real detail: preview ? 0.6 : 1
  readonly property var cfg: Config.o.background.visualiser
  readonly property string style: VM.styleOf(cfg.style)
  readonly property var state: VM.create()
  readonly property var targets: {
    const v = values.slice(0, VM.MAX_BARS)
    return cfg.monstercat ? VM.monstercat(v) : v
  }

  onTargetsChanged: if (state.settled && VM.wakes(state, targets)) wake()
  Connections {
    target: root.cfg
    function onIdleModeChanged() { root.wake() }
    function onIdleTimeoutChanged() { root.wake() }
    function onSensitivityChanged() { root.wake() }
  }
  function wake() { state.settled = false; frame.settled = false }

  FrameAnimation {
    id: frame
    property bool settled: false
    property real held: 0
    running: root.running && !settled
    onRunningChanged: held = 0
    onTriggered: {
      held += frameTime
      // Nothing playing: the drift is slow, and half the frames are enough.
      if (held < (root.state.idle >= 1 ? 1 / 31 : 1 / 61)) return
      const dt = held
      held = 0
      VM.advance(root.state, root.targets, dt, root.cfg, root.preview)
      root.push()
      settled = root.state.settled
    }
  }

  function push() {
    const s = state
    data.count = Math.max(1, s.value.length)
    for (let b = 0; b < 8 && b * 16 < s.value.length; b++) {
      data["v" + b] = Qt.matrix4x4(VM.block(s.value, b * 16))
      data["p" + b] = Qt.matrix4x4(VM.block(s.peak, b * 16))
      data["s" + b] = Qt.matrix4x4(VM.block(s.spark, b * 16))
    }
    quad.time = s.time
    quad.beat = s.beat
    quad.idle = cfg.idleMode === "ambient" ? s.idle : 0
    quad.opacity = s.fade
  }

  function role(name) {
    switch (name) {
    case "secondary": return Colours.m3secondary
    case "tertiary": return Colours.m3tertiary
    case "inversePrimary": return Colours.m3inversePrimary
    case "onSurface": return Colours.m3onSurface
    case "primaryContainer": return Colours.m3primaryContainer
    case "secondaryContainer": return Colours.m3secondaryContainer
    case "tertiaryContainer": return Colours.m3tertiaryContainer
    case "inverseSurface": return Colours.m3inverseSurface
    }
    return Colours.m3primary
  }
  property color primary: role(cfg.primaryColorRole)
  property color secondary: role(cfg.secondaryColorRole)
  property color accent: role(cfg.accentColorRole)
  Behavior on primary { CAnim {} }
  Behavior on secondary { CAnim {} }
  Behavior on accent { CAnim {} }
  // A color property would reach the shader premultiplied.
  function plain(c) { return Qt.vector4d(c.r, c.g, c.b, cfg.opacity) }

  ShaderEffect {
    id: data
    width: count
    height: 1
    blending: false
    fragmentShader: Qt.resolvedUrl("../../shaders/visualiser_data.frag.qsb")
    property real count: 1
    property matrix4x4 v0; property matrix4x4 v1; property matrix4x4 v2; property matrix4x4 v3
    property matrix4x4 v4; property matrix4x4 v5; property matrix4x4 v6; property matrix4x4 v7
    property matrix4x4 p0; property matrix4x4 p1; property matrix4x4 p2; property matrix4x4 p3
    property matrix4x4 p4; property matrix4x4 p5; property matrix4x4 p6; property matrix4x4 p7
    property matrix4x4 s0; property matrix4x4 s1; property matrix4x4 s2; property matrix4x4 s3
    property matrix4x4 s4; property matrix4x4 s5; property matrix4x4 s6; property matrix4x4 s7
    // An unset matrix is the identity, which would be four full bars.
    Component.onCompleted: {
      const none = Qt.matrix4x4(VM.zeros(16))
      for (const k of ["v", "p", "s"]) for (let b = 0; b < 8; b++) data[k + b] = none
    }
  }
  ShaderEffectSource {
    id: strip
    sourceItem: data
    hideSource: true
    smooth: false
    width: 1; height: 1
    visible: false
    textureSize: Qt.size(data.count, 1)
  }

  ShaderEffect {
    id: quad
    anchors.fill: parent
    blending: true
    fragmentShader: Qt.resolvedUrl("../../shaders/visualiser_" + root.style + ".frag.qsb")

    property real time: 0
    property real beat: 0
    property real idle: 0
    readonly property var opts: VM.styleFloats(root.style, root.cfg.options)

    property var dataTex: strip
    property vector4d dims: Qt.vector4d(width, height, Screen.devicePixelRatio, time)
    property vector4d params0: Qt.vector4d(data.count, Tk.rounding.medium * root.cfg.rounding * root.detail,
      Tk.spacing.extraSmall * root.cfg.spacing * root.detail, root.heightScale)
    property vector4d params1: Qt.vector4d(VM.edgeOf(root.cfg.position), root.cfg.layout === "full" ? 1 : 0, root.cfg.mirrored ? 1 : 0,
      root.cfg.layout === "symmetric" ? 0 : VM.clamp(root.cfg.centerGap, 0, 0.9))
    property vector4d params2: Qt.vector4d(VM.gradientOf(root.cfg.gradientMode), VM.clamp(root.cfg.glow, 0, 1), beat, idle)
    property vector4d styleOpts: Qt.vector4d(opts[0], opts[1], opts[2], opts[3])
    property vector4d primaryColor: root.plain(root.primary)
    property vector4d secondaryColor: root.plain(root.secondary)
    property vector4d accentColor: root.plain(root.accent)
  }
}
