import QtQuick
import ".."

// Caelestia's Anim: expressive spatial by default.
// type: fastSpatial | spatial | slowSpatial | fastEffects | effects | slowEffects
//       | standardSmall | standard | standardLarge | standardExtraLarge | emphasized | emphasizedLarge
//       | morphIn | morphOut (Morph motion's drawers and popout switches, core/Morph.qml)
NumberAnimation {
  property string type: "spatial"
  readonly property var _spec: type === "morphIn" ? [Morph.slideIn, Morph.curveIn]
    : type === "morphOut" ? [Morph.slideOut, Morph.curveOut]
    : Tk.animations[type] || Tk.animations.spatial
  duration: _spec[0]
  easing.type: Easing.BezierSpline
  easing.bezierCurve: _spec[1]
}
