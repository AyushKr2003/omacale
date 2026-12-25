import QtQuick
import "../.."

// Caelestia components/containers/StyledListView.qml (see MFlickable).
ListView {
  id: root
  property bool doneFakeFlick

  maximumFlickVelocity: 3000
  rebound: Transition {
    onRunningChanged: {
      if (!running && !root.doneFakeFlick) {
        root.doneFakeFlick = true
        root.flick(1, 1)
        root.flick(-1, -1)
        Qt.callLater(() => root.cancelFlick())
      }
    }
    Anim { properties: "x,y" }
  }
  Timer { running: root.doneFakeFlick; interval: 10; onTriggered: root.doneFakeFlick = false }

  // Settings › Motion › Scroll speed; does nothing at 1. A property, not a
  // child: a child would land in the content.
  readonly property QtObject wheelSpeed: WheelSpeed { view: root }
}
