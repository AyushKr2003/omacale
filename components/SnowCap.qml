import QtQuick
import QtQuick.Shapes
import ".."
import "../core/WinterModel.js" as Winter

// Static snow cap resting on a pill's top edge regardless of bar orientation.
// Drawn with CurveRenderer in two tones; tinted in light mode so it still
// reads clearly against near-white pills. On a vertical bar the path does not
// depend on `height`, so animating Workspaces.implicitHeight never flickers.
Item {
  id: root

  property real radius: Math.min(width, height) / 2
  property string seed: ""
  property bool vertical: true

  anchors.fill: parent
  enabled: false

  readonly property var paths: Winter.snowCapPaths(
    width,
    vertical ? 100 : height,
    radius,
    vertical,
    Tk.uiScale,
    seed
  )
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
}
