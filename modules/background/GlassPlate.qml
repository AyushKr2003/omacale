import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../.."

// The plate under a desktop widget or the cookie clock: the fork's
// modules/background/components/WidgetSurface.qml. It draws the wallpaper
// blurred inside the plate; Omarchy draws the wallpaper in another window, so
// here the blur is Hyprland's (Bar.applyDesktopBlur), seen through the plate,
// and there is no "frosted" style, which is a shader over those pixels.
//
// Its shadow falls outside the plate only: under a see-through one it would
// show through and darken the glass, which the fork's opaque copy never does.
Item {
  id: root

  property string style: "glass"        // glass | blur | material
  property bool blurred: true           // Hyprland blurs what is behind it
  property real strength: 0.7           // the fork's plateOpacity
  property real least: 0.16             // the plate's own alpha, at least
  property color solid: Colours.palette.m3surfaceContainer
  // A Material shape, or "rounded" for a rectangle of `radius`.
  property string shape: "rounded"
  property real radius: Tk.rounding.extraLarge
  property int samples: 240
  // The shape's share of the plate, and how far it is turned: the light on it
  // stays above.
  property real fit: 1
  property real turn: 0
  property bool shadow: true
  property real shadowOpacity: 0.35
  property real shadowBlur: 0.6
  property real shadowOffset: 4

  readonly property bool shaped: shape !== "rounded"
  readonly property bool material: style === "material"
  readonly property bool glass: style === "glass"
  readonly property real alpha: {
    const at = (v, lo, hi) => Math.max(least, Math.max(lo, Math.min(hi, v)))
    if (style === "blur") return blurred ? at(strength > 0 ? strength * 0.78 : 0.48, 0.28, 0.76) : Math.max(0.85, strength)
    return blurred ? at(strength * 0.56, 0.16, 0.58) : at(strength * 0.68, 0.22, 0.72)
  }
  // `top` painted over `under`, in one colour.
  function over(top, under) {
    const a = top.a + under.a * (1 - top.a), f = a > 0 ? under.a * (1 - top.a) / a : 0, t = a > 0 ? top.a / a : 0
    return Qt.rgba(top.r * t + under.r * f, top.g * t + under.g * f, top.b * t + under.b * f, a)
  }
  readonly property color plate: material ? solid
    : over(Qt.alpha(Colours.m3primary, style === "blur" ? 0.05 : 0.03), Qt.alpha(Colours.palette.m3surface, alpha))
  readonly property color rim: glass ? Qt.alpha(Qt.tint(Colours.m3outlineVariant, Qt.rgba(1, 1, 1, Colours.light ? 0.35 : 0.24)), 0.58)
    : Qt.alpha(Colours.m3outlineVariant, 0.44)

  readonly property bool casts: shadow && shadowOpacity > 0 && !GameMode.enabled && width > 0 && height > 0
  Item {
    id: caster
    anchors.fill: parent
    visible: false
    layer.enabled: root.casts
    Loader { anchors.fill: parent; sourceComponent: root.shaped ? castShape : castRect }
    Component { id: castShape; Item { MShape { anchors.centerIn: parent; width: Math.round(root.width * root.fit); height: Math.round(root.height * root.fit); samples: root.samples; shape: root.shape; color: "black"; rotation: root.turn } } }
    Component { id: castRect; Rectangle { radius: root.radius; color: "black" } }
  }
  MultiEffect {
    visible: root.casts
    anchors.fill: parent
    source: caster
    shadowEnabled: true
    shadowColor: Colours.m3shadow
    shadowOpacity: root.shadowOpacity
    shadowBlur: root.shadowBlur
    shadowVerticalOffset: root.shadowOffset
    maskEnabled: true
    maskSource: caster
    maskInverted: true
  }

  Rectangle {
    visible: !root.shaped
    anchors.fill: parent
    radius: root.radius
    color: root.plate
    border.width: 1
    border.color: root.rim
    Rectangle {
      visible: root.glass
      anchors.fill: parent
      radius: parent.radius
      gradient: Gradient {
        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, Colours.light ? 0.3 : 0.15) }
        GradientStop { position: 0.4; color: Qt.rgba(1, 1, 1, Colours.light ? 0.06 : 0.03) }
        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, Colours.light ? 0.02 : 0.07) }
      }
    }
  }
  MShape {
    visible: root.shaped
    anchors.centerIn: parent
    width: Math.round(root.width * root.fit)
    height: Math.round(root.height * root.fit)
    samples: root.samples
    shape: root.shaped ? root.shape : "circle"
    color: root.plate
    rotation: root.turn
    sheen: root.glass ? light : null
    strokeColor: root.rim
    // m3shapes' 1px line, which it feathers by a pixel on either side.
    strokeWidth: 2
    LinearGradient {
      id: light
      readonly property real a: root.turn * Math.PI / 180
      readonly property real half: root.height / 2
      readonly property real cx: Math.round(root.width * root.fit) / 2
      readonly property real cy: Math.round(root.height * root.fit) / 2
      x1: cx - Math.sin(a) * half; y1: cy - Math.cos(a) * half
      x2: cx + Math.sin(a) * half; y2: cy + Math.cos(a) * half
      GradientStop { position: 0; color: Qt.rgba(1, 1, 1, Colours.light ? 0.3 : 0.15) }
      GradientStop { position: 0.4; color: Qt.rgba(1, 1, 1, Colours.light ? 0.06 : 0.03) }
      GradientStop { position: 1; color: Qt.rgba(0, 0, 0, Colours.light ? 0.02 : 0.07) }
    }
  }
}
