import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import "../../.."
import "../../../core/ClockModel.js" as CM

// Port of the fork's modules/background/clocks/CookieClock.qml.
// Differences: uses Omacale's MShape (subset of M3 shapes), the blur behind the
// glass dial is Hyprland's (Bar.applyDesktopBlur) and there is no frosted one,
// and the ambient spin stops when covered or in Game Mode.
Item {
  id: root

  property real clockScale: 1.0
  property bool covered: false

  readonly property var cfg: Config.o.background.desktopClock
  readonly property var opts: cfg.options
  readonly property bool invert: cfg.invertColors

  readonly property string shapeKey: CM.resolveCookieShape(opts.shape)
  readonly property bool constantlyRotate: !!opts.constantlyRotate
  readonly property bool showTimeIndicators: !!opts.timeIndicators
  readonly property string dialMode: CM.cookieDialMode(opts.dialNumberStyle)
  readonly property string dateMode: CM.cookieDateMode(opts.dateStyle)
  readonly property var hourSpec: CM.cookieHourHand(opts.hourHandStyle)
  readonly property var minSpec: CM.cookieMinuteHand(opts.minuteHandStyle)
  readonly property var secSpec: CM.cookieSecondHand(opts.secondHandStyle)
  readonly property bool needsSeconds: CM.cookieNeedsSeconds(opts.secondHandStyle)

  readonly property bool shouldSpin: constantlyRotate && !covered && !GameMode.enabled
  readonly property real spinFit: constantlyRotate ? 0.80 : 1.0
  readonly property real baseSize: 230
  readonly property real factor: Tk.uiScale * clockScale
  readonly property real dialFactor: factor * spinFit

  function dp(n) { return n * dialFactor }
  function pt(pxSize) { return Math.max(1, Tk.font(Math.round(pxSize * 0.75)) * clockScale * spinFit) }

  // The fork's WidgetSurface: glass and blur are the surface seen through,
  // material a solid container.
  readonly property bool material: cfg.surfaceStyle === "material"
  readonly property bool glass: !material && cfg.surfaceStyle !== "blur"
  readonly property real plateAlpha: material ? (cfg.background.enabled ? cfg.background.opacity : 0.95) : CM.dialAlpha(cfg.surfaceStyle, cfg.background.opacity, cfg.background.blur)
  readonly property color colBg: Qt.alpha(!material ? Colours.palette.m3surface : invert ? Colours.m3primary : Colours.m3primaryContainer, plateAlpha)
  readonly property color colOnBg: !material ? Colours.m3onSurface : invert ? Colours.m3onPrimary : Colours.m3onPrimaryContainer
  readonly property color colHour: invert ? Colours.m3primaryContainer : Colours.m3primary
  readonly property color colMin: invert ? Colours.m3tertiaryContainer : Colours.m3tertiary
  readonly property color colSec: invert ? Colours.m3secondaryContainer : Colours.m3secondary
  // The date's tiles: the fork's 20% white while the dial is see-through.
  readonly property color colDate: cfg.background.blur ? Qt.rgba(1, 1, 1, 0.2) : Colours.palette.m3surfaceContainerHigh
  readonly property color colDayBg: !material ? colDate : Qt.alpha(invert ? Colours.m3tertiary : Colours.m3tertiaryContainer, plateAlpha)
  readonly property color colOnDay: !material ? Colours.m3onSurface : invert ? Colours.m3onTertiary : Colours.m3onTertiaryContainer
  readonly property color colMonthBg: !material ? colDate : Qt.alpha(invert ? Colours.m3secondary : Colours.m3secondaryContainer, plateAlpha)
  readonly property color colOnMonth: !material ? Colours.m3onSurface : invert ? Colours.m3onSecondary : Colours.m3onSecondaryContainer
  readonly property color colRim: material ? Qt.alpha(Colours.m3outlineVariant, 0.44) : Qt.alpha(Qt.tint(Colours.m3outlineVariant, Qt.rgba(1, 1, 1, Colours.light ? 0.35 : 0.24)), 0.85)

  readonly property string hourStr: Sys.hour(clock.date)
  readonly property string minStr: Qt.formatTime(clock.date, "mm")
  readonly property string dayStr: Qt.formatDate(clock.date, "d")
  readonly property string monthStr: Qt.formatDate(clock.date, "MM")

  implicitWidth: Math.round(baseSize * factor)
  implicitHeight: Math.round(baseSize * factor)

  SystemClock {
    id: clock
    precision: root.needsSeconds && !root.covered && !GameMode.enabled ? SystemClock.Seconds : SystemClock.Minutes
  }

  Item {
    id: rotator
    visible: false
    property real ambient: 0

    function sync() {
      spinAnim.stop()
      if (root.covered || GameMode.enabled) return
      if (root.constantlyRotate) {
        resetAnim.stop()
        spinAnim.start()
      } else if (ambient > 0.5) {
        resetAnim.to = ambient > 180 ? 360 : 0
        resetAnim.restart()
      }
    }

    RotationAnimation on ambient {
      id: spinAnim
      running: false
      duration: 30000
      from: 0
      to: 360
      loops: Animation.Infinite
    }

    Anim {
      id: resetAnim
      target: rotator
      property: "ambient"
      type: "spatial"
      onStopped: rotator.ambient = 0
    }
  }

  onShouldSpinChanged: rotator.sync()
  Component.onCompleted: rotator.sync()

  Item {
    anchors.fill: parent
    layer.enabled: root.cfg.shadow.enabled && !GameMode.enabled
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: Colours.m3shadow
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
    }

    MShape {
      anchors.centerIn: parent
      width: Math.round(parent.width * root.spinFit)
      height: Math.round(parent.height * root.spinFit)
      implicitSize: width
      samples: 288
      shape: root.shapeKey
      color: root.colBg
      strokeColor: root.colRim
      strokeWidth: 1
      rotation: rotator.ambient
      sheen: root.glass ? glassSheen : null
      // Lit from above however the dial is turned.
      LinearGradient {
        id: glassSheen
        readonly property real a: rotator.ambient * Math.PI / 180
        readonly property real half: root.height / 2
        readonly property real mid: Math.round(root.width * root.spinFit) / 2
        x1: mid - Math.sin(a) * half; y1: mid - Math.cos(a) * half
        x2: mid + Math.sin(a) * half; y2: mid + Math.cos(a) * half
        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, Colours.light ? 0.3 : 0.15) }
        GradientStop { position: 0.4; color: Qt.rgba(1, 1, 1, Colours.light ? 0.06 : 0.03) }
        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, Colours.light ? 0.02 : 0.07) }
      }
    }
  }

  Item {
    anchors.centerIn: parent
    width: Math.round(root.baseSize * root.dialFactor)
    height: width

    // Dial markings: numbers (3/6/9/12), 12 dots, or full 60 ticks.
    Repeater {
      model: root.dialMode === "numbers" ? 4 : 0
      Item {
        id: numSlot
        required property int index
        anchors.fill: parent
        rotation: 90 * (index + 1)
        Item {
          anchors.top: parent.top
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.topMargin: root.dp(12)
          width: root.dp(60)
          height: width
          MText {
            anchors.centerIn: parent
            rotation: -numSlot.rotation
            text: String((numSlot.index + 1) * 3)
            color: Qt.alpha(root.colOnBg, 0.22)
            font.family: Tk.dial
            font.pointSize: root.pt(52)
            weight: Font.Normal
            axes: ({})
            renderType: Text.QtRendering
          }
        }
      }
    }

    Repeater {
      model: root.dialMode === "dots" ? 12 : 0
      Item {
        required property int index
        anchors.fill: parent
        rotation: 30 * index
        Rectangle {
          anchors.left: parent.left
          anchors.leftMargin: root.dp(14)
          anchors.verticalCenter: parent.verticalCenter
          width: root.dp(6)
          height: width
          radius: width / 2
          color: Qt.alpha(root.colOnBg, 0.6)
        }
      }
    }

    Repeater {
      model: root.dialMode === "full" ? 12 : 0
      Item {
        required property int index
        anchors.fill: parent
        rotation: 30 * index
        Rectangle {
          anchors.left: parent.left
          anchors.leftMargin: root.dp(12)
          anchors.verticalCenter: parent.verticalCenter
          width: root.dp(12)
          height: Math.max(1, root.dp(3))
          radius: height / 2
          color: Qt.alpha(root.colOnBg, 0.6)
        }
      }
    }

    Repeater {
      model: root.dialMode === "full" ? 60 : 0
      Item {
        required property int index
        visible: index % 5 !== 0
        anchors.fill: parent
        rotation: 6 * index
        Rectangle {
          anchors.left: parent.left
          anchors.leftMargin: root.dp(12)
          anchors.verticalCenter: parent.verticalCenter
          width: root.dp(5)
          height: Math.max(1, root.dp(1.5))
          radius: height / 2
          color: Qt.alpha(root.colOnBg, 0.3)
        }
      }
    }

    // Stacked digital backdrop.
    Column {
      anchors.centerIn: parent
      spacing: -root.dp(15)
      opacity: root.showTimeIndicators ? 1 : 0
      visible: opacity > 0
      scale: 1.4 - 0.4 * opacity
      Behavior on opacity { Anim { type: "effects" } }
      Behavior on scale { Anim {} }

      MText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.hourStr
        color: Qt.alpha(root.colOnBg, 0.4)
        font.family: Tk.dial
        font.pointSize: root.pt(70)
        weight: Font.Normal
        font.letterSpacing: root.dp(4)
        axes: ({})
        renderType: Text.QtRendering
      }
      MText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.minStr
        color: Qt.alpha(root.colOnBg, 0.4)
        font.family: Tk.dial
        font.pointSize: root.pt(70)
        weight: Font.Normal
        font.letterSpacing: root.dp(4)
        axes: ({})
        renderType: Text.QtRendering
      }
    }

    // Minute hand.
    Item {
      anchors.fill: parent
      opacity: root.minSpec.visible ? 1 : 0
      visible: opacity > 0
      rotation: CM.minuteAngle(clock.date.getMinutes())
      Behavior on opacity { Anim { type: "effects" } }
      Behavior on rotation {
        RotationAnimation {
          direction: RotationAnimation.Clockwise
          duration: Tk.durations.defaultSpatial
          easing.type: Easing.BezierSpline
          easing.bezierCurve: Tk.curves.defaultSpatial
        }
      }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width / 2 - height / 2 - root.dp(root.minSpec.tail)
        width: root.dp(root.minSpec.length)
        height: Math.max(2, root.dp(root.minSpec.width))
        radius: height / 2
        color: root.colMin
        Behavior on x { Anim {} }
        Behavior on height { Anim {} }
      }
    }

    // Hour hand.
    Item {
      anchors.fill: parent
      opacity: root.hourSpec.visible ? 1 : 0
      visible: opacity > 0
      rotation: CM.hourAngle(clock.date.getHours(), clock.date.getMinutes())
      Behavior on opacity { Anim { type: "effects" } }
      Behavior on rotation {
        RotationAnimation {
          direction: RotationAnimation.Clockwise
          duration: Tk.durations.defaultSpatial
          easing.type: Easing.BezierSpline
          easing.bezierCurve: Tk.curves.defaultSpatial
        }
      }
      property real fillAlpha: root.hourSpec.fillAlpha
      Behavior on fillAlpha { Anim {} }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width / 2 - height / 2
        width: root.dp(root.hourSpec.length)
        height: Math.max(2, root.dp(root.hourSpec.width))
        radius: height / 2
        color: Qt.alpha(root.colHour, parent.fillAlpha)
        border.color: root.colHour
        border.width: Math.max(2, root.dp(4))
        Behavior on x { Anim {} }
        Behavior on height { Anim {} }
      }
    }

    // Second hand.
    Item {
      anchors.fill: parent
      opacity: root.secSpec.visible ? 1 : 0
      visible: opacity > 0
      rotation: CM.secondAngle(clock.date.getSeconds())
      Behavior on opacity { Anim { type: "effects" } }
      Behavior on rotation {
        RotationAnimation {
          direction: RotationAnimation.Clockwise
          duration: Tk.durations.fastSpatial
          easing.type: Easing.OutQuad
        }
      }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width / 2 - 1
        width: root.secSpec.showLine ? root.dp(root.secSpec.lineLength) : 0
        height: 2
        radius: 1
        color: root.colSec
        visible: width > 0
        Behavior on width { Anim {} }
      }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width / 2 + root.dp(root.secSpec.dotCenter) - width / 2
        width: root.dp(root.secSpec.dotSize)
        height: width
        radius: width / 2
        scale: root.secSpec.showDot ? 1 : 0
        visible: scale > 0
        color: root.colSec
        Behavior on scale { Anim {} }
      }
    }

    // Centre pin.
    Rectangle {
      z: 12
      anchors.centerIn: parent
      width: root.dp(10)
      height: width
      radius: width / 2
      color: root.colMin
    }

    // Date badges: bubble (pentagon day + pill month), rect or border.
    Item {
      anchors.fill: parent
      opacity: root.dateMode === "bubble" ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { Anim { type: "effects" } }

      Item {
        z: 10
        x: root.dp(2)
        y: root.dp(2)
        width: root.dp(52)
        height: width
        MShape {
          anchors.fill: parent
          implicitSize: parent.width
          shape: "pentagon"
          color: root.colDayBg
        }
        MText {
          anchors.centerIn: parent
          text: root.dayStr
          color: root.colOnDay
          font.family: Tk.dial
          font.pointSize: root.pt(22)
          weight: Font.Normal
          axes: ({})
          renderType: Text.QtRendering
        }
      }

      Item {
        z: 10
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: root.dp(2)
        anchors.bottomMargin: root.dp(2)
        width: root.dp(52)
        height: width
        MShape {
          anchors.fill: parent
          implicitSize: parent.width
          shape: "pill"
          color: root.colMonthBg
        }
        MText {
          anchors.centerIn: parent
          text: root.monthStr
          color: root.colOnMonth
          font.family: Tk.dial
          font.pointSize: root.pt(20)
          weight: Font.Normal
          axes: ({})
          renderType: Text.QtRendering
        }
      }
    }

    Item {
      anchors.fill: parent
      opacity: root.dateMode === "rect" || root.dateMode === "border" ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { Anim { type: "effects" } }

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: root.dp(16)
        width: root.dp(36)
        height: root.dp(28)
        radius: root.dp(6)
        color: root.dateMode === "rect" ? root.colMonthBg : "transparent"
        border.color: root.dateMode === "border" ? root.colMonthBg : "transparent"
        border.width: root.dateMode === "border" ? 2 : 0
        MText {
          anchors.centerIn: parent
          text: root.dayStr
          color: root.dateMode === "border" ? root.colOnBg : root.colOnMonth
          font.family: Tk.dial
          font.pointSize: root.pt(14)
          weight: Font.Normal
          axes: ({})
          renderType: Text.QtRendering
        }
      }
    }
  }
}
