import QtQuick
import ".."
import "../core/WinterModel.js" as Winter

// The turn of winter's workspace snowflake: each change of `step` flicks it in
// that direction (core/WinterModel.js spin). Frames run only until it rests.
Item {
  id: root

  property int step: -1        // below 0: none in front
  property bool shown: true
  property real angle: 0
  property int last: -1
  property bool moving: false
  readonly property var model: Winter.createSpin()
  readonly property bool live: shown && Preset.moving

  Component.onCompleted: last = step
  onStepChanged: {
    if (live && last >= 0 && step >= 0) {
      Winter.spinKick(model, step - last)
      moving = model.moving
    }
    last = step
  }
  onLiveChanged: {
    if (live || !moving) return
    Winter.spinStop(model)
    angle = model.angle
    moving = false
  }

  FrameAnimation {
    property real held: 0
    running: root.moving
    onRunningChanged: held = 0
    onTriggered: {
      held += Math.min(frameTime, 0.1)
      if (held < 1 / 62) return
      Winter.spinStep(root.model, held)
      held = 0
      root.angle = root.model.angle
      root.moving = root.model.moving
    }
  }
}
