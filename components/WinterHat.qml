import QtQuick
import QtQuick.Shapes
import ".."

// Small flat M3 knitted winter hat perched on the bar logo while Preset.barSnow
// is active. Designed on a 24x20 box and drawn with CurveRenderer so it stays
// crisp at ~12px and at any uiScale.
Item {
  id: root

  enabled: false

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
    ShapePath {
      strokeWidth: -1
      fillColor: root.trimColor
      PathSvg { path: root.pomPath }
    }
  }
}
