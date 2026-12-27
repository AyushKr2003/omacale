import QtQuick
import QtQuick.Shapes
import ".."
import "../core/SnowModel.js" as SM

// Cartoon snowfall: a Repeater of crystal images (assets/snow/) moved by one
// FrameAnimation at no more than 60 updates/s, over an optional drift that
// builds where they land. The physics is core/SnowModel.js. `running: false`
// eases time to a stop, after which nothing runs and the flakes stay put.
Item {
  id: root

  property bool running: true
  property real amount: 0.5
  property real drift: 0               // the drift's height; 0 is none
  property real sizeScale: 1
  property color colour: Colours.light ? "#e4f0fa" : "#eef6fc"   // the drift

  property var world: null
  property bool live: false
  property string crest: ""
  property string bank: ""

  readonly property real unit: Tk.px(100) / 100
  readonly property real dpr: Screen.devicePixelRatio

  function paintDrift() {
    world.driftDirty = false
    bank = SM.driftPath(world, true)
    crest = SM.driftPath(world, false)
  }

  // A shove of wind (+x right, +y down). It waits in the model, so one given
  // while covered plays as the snow wakes. `puff` is one at creation.
  property real puff: 0
  function gust(x, y) { if (world) SM.gust(world, x, y) }

  // Writes the model to the items. While the shell starts, the Repeater can
  // still be making them: what isn't there yet is written once it is.
  function sync() {
    let missing = false
    const fs = world.flakes
    while (slots.count < fs.length) slots.append({})
    while (slots.count > fs.length) slots.remove(slots.count - 1)
    for (let i = 0; i < fs.length; i++) {
      const f = fs[i]
      const item = flakes.itemAt(i)
      if (!item) { missing = true; continue }
      if (f.dirty) {
        f.dirty = false
        item.design = f.design
        item.side = Math.round(f.size)
        item.z = f.layer + 1
        item.base = [0.7, 0.92, 1][f.layer]
        item.rotation = f.angle
      }
      item.x = f.x - item.side / 2
      item.y = f.y - item.side / 2
      if (f.melt < 0) item.rotation = f.angle
      if (f.fx) {
        f.fx = false
        item.scale = f.scale
        item.opacity = f.alpha * item.base
      }
    }
    if (missing) Qt.callLater(root.sync)
  }

  // Size, amount or drift changed.
  function refit() {
    if (!world) return
    SM.setDrift(world, drift)
    SM.resize(world, width, height)
    SM.setAmount(world, amount)
    sync()
    if (world.driftDirty) paintDrift()
  }

  onWidthChanged: refit()
  onHeightChanged: refit()
  onAmountChanged: refit()
  onDriftChanged: refit()
  onUnitChanged: if (world) world.unit = unit
  onRunningChanged: {
    if (!world) return
    SM.setRunning(world, running)
    if (running) live = true
  }
  Component.onCompleted: {
    world = SM.create({ seed: Date.now(), unit: unit, sizeScale: sizeScale, running: running })
    live = running
    refit()
    gust(0, puff)
  }

  FrameAnimation {
    property real held: 0
    property real unpainted: 0
    running: root.live && root.visible && slots.count > 0 && root.width > 0 && root.height > 0
    onRunningChanged: held = 0
    onTriggered: {
      held += Math.min(frameTime, SM.MAX_DT)
      if (held < 1 / 62) return
      SM.advance(root.world, held)
      unpainted += held
      held = 0
      root.sync()
      if (root.world.driftDirty && unpainted >= 1) {
        unpainted = 0
        root.paintDrift()
      }
      if (!SM.active(root.world)) root.live = false
    }
  }

  Loader {
    anchors.fill: parent
    active: root.drift > 0
    sourceComponent: Shape {
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeWidth: -1
        fillGradient: LinearGradient {
          x1: 0; x2: 0
          y1: root.height - root.drift * 1.2; y2: root.height
          GradientStop { position: 0; color: root.colour }
          GradientStop { position: 1; color: Qt.tint(root.colour, "#405f8fbd") }
        }
        PathSvg { path: root.bank }
      }
      ShapePath {
        strokeWidth: Math.max(1, Tk.px(1.5))
        strokeColor: "#a0618cb4"
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathSvg { path: root.crest }
      }
    }
  }

  ListModel { id: slots }

  // Each design is rasterised once per size, so the scene graph shares and
  // batches the textures.
  Repeater {
    id: flakes
    model: slots
    Image {
      property int design: 0
      property int side: 0
      property real base: 1
      width: side
      height: side
      sourceSize: Qt.size(Math.ceil(side * root.dpr), Math.ceil(side * root.dpr))
      source: side > 0 ? Qt.resolvedUrl(design ? "../assets/snow/flake" + design + ".svg" : "../assets/snow/dot.svg") : ""
      smooth: true
    }
  }
}
