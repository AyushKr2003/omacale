import QtQuick
import QtQuick.Shapes
import ".."
import "../core/WinterModel.js" as Winter
import "../core/CapModel.js" as Cap

// Snow resting on a pill's top edge regardless of bar orientation. Drawn with
// CurveRenderer in two tones; tinted in light mode so it still reads clearly
// against near-white pills. On a vertical bar the path does not depend on
// `height`, so animating Workspaces.implicitHeight never flickers.
//
// A jolt (a press or popout on the bar, the pill changing length, `kick`
// changing) sheds some of it (core/CapModel.js). Frames run only until it
// settles, at most 60 a second; regrowth ticks every 10 s. Never on a battery
// (Preset.moving).
Item {
  id: root

  property real radius: Math.min(width, height) / 2
  property string seed: ""
  property bool vertical: true
  property var kick            // a change jolts it (the workspace in front)

  anchors.fill: parent
  enabled: false

  readonly property var model: Cap.create(seed)
  // The model is plain JS: bumped whenever it moved.
  property int rev: 0
  property bool moving: false
  property bool bare: false    // some has left and not yet grown back
  // The BarContent above, which reports presses and popouts.
  property Item host: null
  readonly property real along: vertical ? height : width
  property real lastAlong: 0

  function geometry() {
    const s = Winter.snowCapSpan(width, height, radius, vertical, Tk.uiScale)
    const w = width
    let bounds = null
    if (host) {
      const o = root.mapFromItem(host, 0, 0)
      bounds = { left: o.x, top: o.y, right: o.x + host.width, bottom: o.y + host.height }
    }
    return { left: s.left, right: s.right, scale: Tk.uiScale, bounds: bounds,
             surface: x => Winter.pillTopY(x, w, s.radius) }
  }
  function refresh() {
    moving = model.moving
    bare = !Cap.full(model)
    rev++
  }
  function jolt(strength, at) {
    if (!Preset.moving || !visible || paths.body === "") return
    if (Cap.jolt(model, strength, at, geometry())) refresh()
  }

  onKickChanged: if (!arming.running) jolt(0.7)
  onAlongChanged: {
    if (!arming.running && !lengthRest.running && lastAlong > 0 && Math.abs(along - lastAlong) > 2) {
      lengthRest.start()
      jolt(0.45)
    }
    lastAlong = along
  }
  Component.onCompleted: {
    lastAlong = along
    Qt.callLater(() => {
      for (let p = root.parent; p; p = p.parent)
        if (typeof p.snowPoked === "function") { root.host = p; return }
    })
  }
  // The bar lays itself out first: that is not a jolt.
  Timer { id: arming; interval: 1500; running: true }
  // A widget whose length keeps changing must not keep the bar moving.
  Timer { id: lengthRest; interval: 20000 }

  Connections {
    target: root.host
    function onSnowPoked(x, y, strength) {
      const p = root.mapFromItem(root.host, x, y)
      if (p.x >= 0 && p.x <= root.width && p.y >= 0 && p.y <= root.height) root.jolt(strength, p.x / root.width)
    }
    function onSnowPopout(along, strength) {
      const p = root.mapFromItem(root.host, root.host.vertical ? 0 : along, root.host.vertical ? along : 0)
      const a = root.vertical ? p.y : p.x
      if (a >= 0 && a <= root.along) root.jolt(strength)
    }
  }
  Connections {
    target: Preset
    function onMovingChanged() {
      if (Preset.moving) return
      Cap.reset(root.model)
      root.refresh()
    }
  }

  FrameAnimation {
    property real held: 0
    running: root.moving && root.visible
    onRunningChanged: held = 0
    onTriggered: {
      held += Math.min(frameTime, 0.1)
      if (held < 1 / 62) return
      Cap.advance(root.model, held, root.geometry())
      held = 0
      root.refresh()
    }
  }
  Timer {
    interval: 10000
    repeat: true
    running: root.bare && !root.moving && root.visible && Preset.moving
    onTriggered: if (Cap.regrow(root.model, interval / 1000)) root.refresh()
  }

  readonly property var paths: {
    void root.rev
    return Winter.snowCapPaths(width, vertical ? 100 : height, radius, vertical, Tk.uiScale, seed,
                               model.fill, model.sway)
  }
  readonly property color bodyColor: Colours.light
    ? Colours.mix(Qt.rgba(0.96, 0.99, 1.0, 1), Colours.m3primaryContainer, 0.45)
    : Colours.mix(Qt.rgba(0.95, 0.98, 1.0, 1), Colours.m3primaryContainer, 0.10)
  readonly property color lipColor: Colours.light
    ? Colours.mix(Colours.m3primaryContainer, Colours.m3primary, 0.30)
    : Colours.mix(Qt.rgba(0.75, 0.87, 0.96, 1), Colours.m3primary, 0.22)

  Shape {
    anchors.fill: parent
    visible: root.width > 0 && root.height > 0 && root.paths.body !== ""
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeWidth: -1
      fillColor: root.bodyColor
      PathSvg { path: root.paths.body }
    }
    ShapePath {
      strokeWidth: -1
      fillColor: root.lipColor
      PathSvg { path: root.paths.lip }
    }
  }

  // Clumps and powder, only while some is in the air.
  Loader {
    active: root.moving
    sourceComponent: Item {
      Repeater {
        model: 16
        Rectangle {
          required property int index
          readonly property var p: { void root.rev; const q = root.model.parts[index]; return q ? Object.assign({}, q) : null }
          visible: !!p
          width: p ? p.r * 2 * p.size : 0
          height: width * 0.85
          radius: height / 2
          x: p ? p.x - width / 2 : 0
          y: p ? p.y - height / 2 : 0
          rotation: p ? p.angle : 0
          opacity: p ? p.alpha : 0
          color: root.bodyColor
        }
      }
    }
  }
}
