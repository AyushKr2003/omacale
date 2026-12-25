import QtQuick
import "../.."

// Open/close timeline for the radial power dial (ported from the fork's
// MenuMotion.qml). Durations follow Tk.durations / appearance.animScale.
Item {
  id: root

  property bool opened: false
  property real panelReveal: 0
  property real backdropReveal: 0
  property real clockReveal: 0
  property real detailsReveal: 0
  property real dialReveal: 0
  property real spatialReveal: 0
  readonly property real contentReveal: clockReveal
  readonly property real expansion: Math.max(0, Math.min(1, spatialReveal))
  readonly property real cornerReveal: Math.max(0, spatialReveal)
  property bool initialized: false
  readonly property bool animating: enter.running || leave.running
  readonly property bool active: opened || animating || panelReveal > 0 || backdropReveal > 0 || cornerReveal > 0 || dialReveal > 0 || clockReveal > 0 || detailsReveal > 0

  signal closed()

  function transition() {
    if (opened) {
      leave.stop()
      enter.restart()
    } else {
      enter.stop()
      leave.restart()
    }
  }

  visible: false
  onOpenedChanged: if (initialized) transition()
  Component.onCompleted: {
    initialized = true
    if (opened) transition()
  }

  ParallelAnimation {
    id: enter

    NumberAnimation {
      target: root
      property: "panelReveal"
      to: 1
      duration: Tk.durations.slowEffects
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Tk.curves.emphasizedDecel
    }
    NumberAnimation {
      target: root
      property: "backdropReveal"
      to: 1
      duration: Tk.durations.fastSpatial
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Tk.curves.emphasizedDecel
    }
    Anim {
      target: root
      property: "spatialReveal"
      to: 1
      type: "spatial"
    }
    SequentialAnimation {
      PauseAnimation { duration: Math.round(45 * Tk.animScale) }
      NumberAnimation {
        target: root
        property: "dialReveal"
        to: 1
        duration: Tk.durations.fastSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Tk.curves.emphasizedDecel
      }
    }
    SequentialAnimation {
      PauseAnimation { duration: Math.round(80 * Tk.animScale) }
      NumberAnimation {
        target: root
        property: "clockReveal"
        to: 1
        duration: Tk.durations.normal
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Tk.curves.emphasizedDecel
      }
    }
    SequentialAnimation {
      PauseAnimation { duration: Math.round(130 * Tk.animScale) }
      NumberAnimation {
        target: root
        property: "detailsReveal"
        to: 1
        duration: Tk.durations.normal
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Tk.curves.emphasizedDecel
      }
    }
  }

  ParallelAnimation {
    id: leave

    NumberAnimation {
      target: root
      property: "detailsReveal"
      to: 0
      duration: Tk.durations.fastEffects
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Tk.curves.emphasizedAccel
    }
    NumberAnimation {
      target: root
      property: "clockReveal"
      to: 0
      duration: Tk.durations.defaultEffects
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Tk.curves.emphasizedAccel
    }
    NumberAnimation {
      target: root
      property: "dialReveal"
      to: 0
      duration: Tk.durations.defaultEffects
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Tk.curves.emphasizedAccel
    }
    NumberAnimation {
      target: root
      property: "backdropReveal"
      to: 0
      duration: Tk.durations.defaultEffects
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Tk.curves.emphasizedAccel
    }
    NumberAnimation {
      target: root
      property: "panelReveal"
      to: 0
      duration: Tk.durations.defaultEffects
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Tk.curves.emphasizedAccel
    }
    Anim {
      target: root
      property: "spatialReveal"
      to: 0
      type: "fastSpatial"
    }
    // Keep the corner cutout visible until its spatial retraction finishes.
    onFinished: {
      if (!root.opened) {
        root.dialReveal = 0
        root.closed()
      }
    }
  }
}
