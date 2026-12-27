import QtQuick
import QtQuick.Shapes
import ".."
import "../core/WinterModel.js" as Winter

// Small flat M3 knitted winter hat perched on the bar logo while Preset.barSnow
// is active. Designed on a 24x20 box and drawn with CurveRenderer so it stays
// crisp at ~12px and at any uiScale. Hovering or pressing the logo rocks it, as
// a workspace switch does lightly, and the pompom lags behind
// (core/WinterModel.js hat); frames run only until it rests.
Item {
  id: root

  enabled: false

  property bool hovered: false
  property bool pressed: false
  property int workspace: 0
  property int lastWorkspace: 0

  readonly property var model: Winter.createHat()
  property real hatAngle: 0
  property real pomAngle: 0
  property bool moving: false

  function apply() {
    hatAngle = model.hat
    pomAngle = model.pom
    moving = model.moving
  }
  function kick(strength) {
    if (!Preset.moving || !visible) return
    Winter.hatKick(model, strength)
    moving = model.moving
  }
  onHoveredChanged: if (hovered) kick(0.9)
  onPressedChanged: if (pressed) kick(-1)
  onWorkspaceChanged: {
    if (lastWorkspace > 0 && workspace > 0) kick(workspace > lastWorkspace ? 0.35 : -0.35)
    lastWorkspace = workspace
  }
  Component.onCompleted: lastWorkspace = workspace
  Connections {
    target: Preset
    function onMovingChanged() {
      if (Preset.moving) return
      Winter.hatReset(root.model)
      root.apply()
    }
  }
  FrameAnimation {
    property real held: 0
    running: root.moving && root.visible
    onRunningChanged: held = 0
    onTriggered: {
      held += Math.min(frameTime, 0.1)
      if (held < 1 / 62) return
      Winter.hatStep(root.model, held)
      held = 0
      root.apply()
    }
  }

  readonly property color trimColor: Colours.light
    ? Colours.mix(Qt.rgba(0.96, 0.99, 1.0, 1), Colours.m3primaryContainer, 0.35)
    : Colours.mix(Qt.rgba(0.95, 0.98, 1.0, 1), Colours.m3primaryContainer, 0.08)

  function pt(x, y) {
    return (Math.round(x * width / 24 * 100) / 100) + " " + (Math.round(y * height / 20 * 100) / 100)
  }

  readonly property string crownPath: width <= 0 || height <= 0 ? ""
    : "M" + pt(2.6, 14.4)
      + "C" + pt(3.2, 7.6) + " " + pt(7.8, 2.2) + " " + pt(13.6, 2.4)
      + "C" + pt(17.2, 2.5) + " " + pt(19.6, 4.6) + " " + pt(20.4, 7.6)
      + "L" + pt(17.6, 8.2)
      + "C" + pt(17.4, 10.6) + " " + pt(17.6, 12.8) + " " + pt(17.6, 14.4)
      + "Z"

  readonly property string brimPath: width <= 0 || height <= 0 ? ""
    : "M" + pt(3.4, 13.0)
      + "L" + pt(16.8, 13.0)
      + "C" + pt(18.6, 13.0) + " " + pt(19.4, 14.2) + " " + pt(19.4, 15.8)
      + "C" + pt(19.4, 17.4) + " " + pt(18.6, 18.6) + " " + pt(16.8, 18.6)
      + "L" + pt(3.4, 18.6)
      + "C" + pt(1.6, 18.6) + " " + pt(0.8, 17.4) + " " + pt(0.8, 15.8)
      + "C" + pt(0.8, 14.2) + " " + pt(1.6, 13.0) + " " + pt(3.4, 13.0)
      + "Z"

  readonly property string pomPath: {
    if (width <= 0 || height <= 0) return ""
    const cx = 20.0 * width / 24
    const cy = 7.9 * height / 20
    const r = Math.min(width / 24, height / 20) * 3.1
    const f = n => Math.round(n * 100) / 100
    return "M" + f(cx - r) + " " + f(cy)
      + "A" + f(r) + " " + f(r) + " 0 1 0 " + f(cx + r) + " " + f(cy)
      + "A" + f(r) + " " + f(r) + " 0 1 0 " + f(cx - r) + " " + f(cy)
      + "Z"
  }

  // Rocks about the middle of the brim.
  Item {
    anchors.fill: parent
    transform: Rotation { origin.x: root.width * 10 / 24; origin.y: root.height * 16 / 20; angle: root.hatAngle }

    Shape {
      anchors.fill: parent
      visible: root.width > 0 && root.height > 0
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeWidth: -1
        fillColor: Colours.m3primary
        PathSvg { path: root.crownPath }
      }
      ShapePath {
        strokeWidth: -1
        fillColor: root.trimColor
        PathSvg { path: root.brimPath }
      }
    }
    // The pompom swings from the crown's tip.
    Shape {
      anchors.fill: parent
      visible: root.width > 0 && root.height > 0
      preferredRendererType: Shape.CurveRenderer
      transform: Rotation { origin.x: root.width * 17 / 24; origin.y: root.height * 5 / 20; angle: root.pomAngle }

      ShapePath {
        strokeWidth: -1
        fillColor: root.trimColor
        PathSvg { path: root.pomPath }
      }
    }
  }
}
