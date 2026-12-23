import QtQuick
import QtQuick.Shapes
import "../../.."

// The fork's StreakFlame.qml: a flame that flickers while `playing`, two
// outlines on a 64-unit grid morphing through four keyframes twice a second.
Item {
  id: root
  property bool playing: false
  property color outer: Colours.m3onTertiaryContainer
  property color inner: Colours.m3tertiaryContainer
  property real progress: rest
  readonly property real rest: 0.088        // upright

  implicitWidth: Tk.px(18)
  implicitHeight: Tk.px(18)

  readonly property var outerFrames: [
    [33.45, 52.82, 25.47, 52.82, 9.82, 46.67, 9.82, 31.95, 9.82, 27.2, 10.89, 19.33, 15.65, 12.83, 20.41, 6.33, 27.16, 2.45, 31.76, 3.63, 36.36, 4.8, 31.87, 11.1, 38.36, 17.74, 42.5, 21.98, 48.48, 25.51, 51.24, 30.88, 56.61, 46.53, 41.42, 52.82, 33.45, 52.82],
    [33.45, 52.82, 25.47, 52.82, 11.05, 47.91, 13.81, 31.49, 15.04, 24.74, 17.64, 18.25, 19.79, 14.98, 21.94, 11.7, 22.55, 5.87, 26.24, 3.58, 30.08, 1.18, 36.35, 6.68, 42.84, 13.32, 46.98, 17.57, 50.17, 23.06, 52.01, 30.27, 56.08, 46.21, 41.42, 52.82, 33.45, 52.82],
    [33.45, 52.82, 25.47, 52.82, 11.36, 48.22, 14.12, 31.8, 15.34, 25.05, 21.79, 19.33, 25.78, 15.29, 29.76, 11.24, 32.37, 3.08, 35.13, 3.02, 37.9, 2.97, 40.65, 2.54, 47.13, 9.18, 48.94, 11.86, 52.47, 16.92, 54, 30.42, 55.98, 47.82, 41.42, 52.82, 33.45, 52.82],
    [33.45, 52.82, 25.47, 52.82, 9.21, 46.99, 11.97, 30.57, 13.2, 23.82, 17.95, 17.33, 21.94, 13.29, 25.93, 9.25, 37.9, 2.56, 41.88, 3.6, 45.87, 4.65, 41.34, 10.96, 44.99, 17.01, 48.63, 23.06, 50.63, 26.58, 51.55, 30.27, 54.92, 47.45, 41.42, 52.82, 33.45, 52.82]
  ]
  readonly property var innerFrames: [
    [47.99, 36.31, 47.99, 30.05, 44.65, 27.39, 39.46, 24.16, 34.64, 21.16, 28.42, 18.88, 26.43, 18.93, 24.14, 18.99, 22.94, 20.67, 21.33, 25.45, 19.94, 29.57, 19.61, 32.52, 19.61, 36.39, 19.61, 43.11, 25.37, 46.74, 33.34, 46.74, 41.31, 46.74, 47.99, 43.03, 47.99, 36.31],
    [47.82, 36.04, 48.73, 29.7, 48.41, 27.83, 46.38, 24.63, 44.49, 21.63, 38.26, 18.86, 34.91, 18.86, 31.78, 18.86, 30.93, 21.55, 28.62, 24.58, 26.3, 27.61, 20.22, 28.48, 20.04, 36.39, 19.9, 43.11, 25.37, 46.74, 33.34, 46.74, 41.31, 46.74, 46.86, 42.7, 47.82, 36.04],
    [47.82, 36.19, 48.05, 33.05, 48.02, 30.12, 47.76, 27.38, 47.42, 23.85, 44.93, 18.88, 41.57, 18.88, 38.44, 18.88, 35, 21.67, 31.23, 24.29, 28.09, 26.47, 19.78, 28.48, 19.61, 36.39, 19.46, 43.11, 25.37, 46.74, 33.34, 46.74, 41.31, 46.74, 47.32, 42.89, 47.82, 36.19],
    [47.78, 36.31, 47.78, 30.05, 44.99, 29.38, 40.65, 25.73, 36.3, 22.08, 36.47, 19.14, 33.11, 19.14, 30.42, 19.14, 24, 22.32, 21.66, 26.28, 19.09, 30.64, 18.91, 31.78, 18.91, 36.31, 18.91, 43.03, 25.37, 46.74, 33.34, 46.74, 41.31, 46.74, 47.78, 43.03, 47.78, 36.31]
  ]
  // The keyframes repeat every quarter; the inner flame runs a little behind
  // and is drawn at three quarters of its size.
  function path(frames, p, scale) {
    const at = ((p % 0.25) + 0.25) % 0.25 * 16, i = Math.floor(at) % 4, u = at - Math.floor(at), k = width / 64
    const a = frames[i], b = frames[(i + 1) % 4]
    const pt = n => {
      const v = a[n] + (b[n] - a[n]) * u, c = n % 2 ? 33 : 33.5
      return ((c + (v - c) * scale) * k).toFixed(2)
    }
    let d = "M" + pt(0) + " " + pt(1)
    for (let n = 2; n < a.length; n += 6) d += "C" + [0, 1, 2, 3, 4, 5].map(o => pt(n + o)).join(" ")
    return d
  }

  NumberAnimation on progress {
    running: root.playing && root.visible
    from: root.rest
    to: root.rest + 1
    duration: 2000
    loops: Animation.Infinite
    onStopped: root.progress = root.rest
  }

  Shape {
    width: root.width
    height: root.height
    // It bobs as it burns.
    y: 4.09 * (1 - Math.sin(2 * Math.PI * (root.progress - root.rest))) * root.width / 64
    preferredRendererType: Shape.CurveRenderer
    ShapePath { strokeWidth: -1; fillColor: root.outer; PathSvg { path: root.path(root.outerFrames, root.progress, 1) } }
    ShapePath { strokeWidth: -1; fillColor: root.inner; PathSvg { path: root.path(root.innerFrames, root.progress - 0.04583, 0.75) } }
  }
}
