import QtQuick
import QtQuick.Shapes
import "../.."

// Material 3 expressive wavy progress line or arc (Caelestia WavyLine). The
// wave scrolls while `running`; its phase is continuous across value changes.
Item {
  id: root
  property bool arc: false
  property real lineWidth: Tk.px(6)
  property real frequency: 5          // waves across fullLength / fullAngle
  property real fullLength: width
  property real radius: Math.max(0, Math.min(width, height) / 2 - lineWidth)
  property real startAngle: 0         // degrees, standard Qt/SVG clockwise
  property real fullAngle: 360        // degrees
  property real value: 1              // 0..1 fraction drawn in arc mode
  property real amplitude: lineWidth * 0.5
  property real amplitudeMultiplier: 1
  property color color: Colours.m3primary
  property bool running: true
  property int period: 2000
  property real phase: 0

  implicitHeight: lineWidth + amplitude * 2

  NumberAnimation on phase {
    running: root.running && root.visible && (root.arc ? root.radius > 0 : root.width > 0)
    from: 0; to: 1
    duration: root.period
    loops: Animation.Infinite
  }

  readonly property var points: {
    const pts = []
    const amp = amplitude * amplitudeMultiplier
    const ph = phase * 2 * Math.PI
    if (arc) {
      const r0 = radius, cx = width / 2, cy = height / 2
      const start = startAngle * Math.PI / 180
      const span = fullAngle * Math.PI / 180
      const draw = span * Math.max(0, Math.min(1, value))
      const n = Math.max(48, Math.ceil(Math.abs(r0 * draw) / 2))
      if (Math.abs(draw) < 1e-4 || r0 <= 0) return [Qt.point(cx, cy)]
      const totalLen = Math.max(1, Math.abs(r0 * span))
      for (let i = 0; i <= n; i++) {
        const u = i / n
        const a = start + draw * u
        const dist = Math.abs(r0 * draw * u)
        const r = r0 + amp * Math.sin(2 * Math.PI * frequency * dist / totalLen + ph)
        pts.push(Qt.point(cx + r * Math.cos(a), cy + r * Math.sin(a)))
      }
      return pts
    }
    const w = Math.max(0, width - lineWidth), mid = height / 2
    const k = 2 * Math.PI * frequency / Math.max(1, fullLength)
    for (let x = 0; x <= w + 0.01; x += 2)
      pts.push(Qt.point(lineWidth / 2 + x, mid + amp * Math.sin(k * x + ph)))
    if (!pts.length) pts.push(Qt.point(lineWidth / 2, mid))
    return pts
  }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      fillColor: "transparent"
      strokeColor: root.color
      strokeWidth: root.lineWidth
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin
      PathPolyline { path: root.points }
    }
  }
}
