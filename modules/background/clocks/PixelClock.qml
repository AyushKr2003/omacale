import QtQuick
import QtQuick.Effects
import Quickshell
import "../../.."
import "../../../core/ClockModel.js" as CM

// Port of the fork's modules/background/clocks/PixelClock.qml.
// Differences: uses Tk.sans (Google Sans Flex) and Tk.clock (Rubik) instead
// of Titan One, no wallpaper blur/frosted masked backdrop (solid plate when
// background.enabled is on), and honours invertColors.
Item {
  id: root

  property real clockScale: 1.0
  property bool covered: false

  readonly property var cfg: Config.o.background.desktopClock
  readonly property var opts: cfg.options
  readonly property bool invert: cfg.invertColors
  readonly property bool useClockFont: opts.font === "clock"
  readonly property bool showDate: !!opts.showDate
  readonly property bool showBg: cfg.background.enabled

  readonly property var lay: CM.pixelLayout(opts.orientation, Sys.h12, showDate)
  readonly property real factor: Tk.uiScale * clockScale
  readonly property int padH: showBg ? Math.round(Tk.padding.largeIncreased * clockScale) : 0
  readonly property int padV: showBg ? Math.round(Tk.padding.large * clockScale) : 0

  function dp(n) { return n * factor }
  function pt(pxSize) { return Math.max(1, Tk.font(Math.round(pxSize * 0.75)) * clockScale) }
  function roleColour(key) {
    switch (key) {
    case "primary": return Colours.m3primary
    case "primaryContainer": return Colours.m3primaryContainer
    case "secondary": return Colours.m3secondary
    case "secondaryContainer": return Colours.m3secondaryContainer
    case "tertiary": return Colours.m3tertiary
    case "tertiaryContainer": return Colours.m3tertiaryContainer
    case "surface": return Colours.palette.m3surface
    case "inverseSurface": return Colours.m3inverseSurface
    case "inverseOnSurface": return Colours.m3inverseOnSurface
    default: return Colours.m3onSurface
    }
  }

  readonly property color tintBold: roleColour(CM.resolveRole(opts.boldColor, "inverseSurface", invert))
  readonly property color tintSoft: roleColour(CM.resolveRole(opts.softColor, "primary", invert))

  readonly property string hourStr: Sys.hour(clock.date)
  readonly property string minStr: Qt.formatTime(clock.date, "mm")
  readonly property string apStr: CM.meridian(clock.date.getHours())
  readonly property string dateStr: CM.formatDateShort(clock.date)

  implicitWidth: Math.round(lay.baseWidth * factor) + padH * 2
  implicitHeight: Math.round(lay.baseHeight * factor) + padV * 2

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  component GlyphTile: MText {
    width: root.dp(root.lay.tileW)
    height: root.dp(root.lay.tileH)
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.QtRendering
    font.family: root.useClockFont ? Tk.clock : Tk.sans
    font.pointSize: root.pt(root.lay.glyphSize)
    weight: Font.Bold
    axes: root.useClockFont ? ({}) : ({ "wght": 1000, "opsz": 144 })
  }

  Item {
    anchors.fill: parent
    layer.enabled: root.cfg.shadow.enabled && !GameMode.enabled
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: Colours.m3shadow
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
    }

    Rectangle {
      visible: root.showBg
      anchors.fill: parent
      radius: Tk.rounding.extraLarge * root.clockScale
      opacity: root.cfg.background.opacity
      color: Colours.palette.m3surface
    }

    Item {
      id: stage
      anchors.centerIn: parent
      width: Math.round(root.lay.baseWidth * root.factor)
      height: Math.round(root.lay.baseHeight * root.factor)

      readonly property int fringeBlur: Math.min(64, Math.max(8, Math.round(root.dp(root.lay.fringeSize) * 2.2)))

      // Digit 0 punched by 1, 2, 3.
      Item {
        id: tileAFace
        anchors.fill: parent
        visible: false
        layer.enabled: true
        GlyphTile { x: root.dp(root.lay.pos[0].x); y: root.dp(root.lay.pos[0].y); text: root.hourStr.charAt(0); color: root.tintBold }
      }
      Item {
        id: tileAPunch
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: stage.fringeBlur; autoPaddingEnabled: false }
        GlyphTile { x: root.dp(root.lay.pos[1].x); y: root.dp(root.lay.pos[1].y); text: root.hourStr.charAt(1); color: "black" }
        GlyphTile { x: root.dp(root.lay.pos[2].x); y: root.dp(root.lay.pos[2].y); text: root.minStr.charAt(0); color: "black" }
        GlyphTile { x: root.dp(root.lay.pos[3].x); y: root.dp(root.lay.pos[3].y); text: root.minStr.charAt(1); color: "black" }
      }
      MultiEffect {
        z: 0
        anchors.fill: parent
        source: tileAFace
        maskSource: tileAPunch
        maskEnabled: true
        maskInverted: true
        maskThresholdMin: 0.08
        maskSpreadAtMin: 0.25
      }

      // Digit 1 punched by 2, 3.
      Item {
        id: tileBFace
        anchors.fill: parent
        visible: false
        layer.enabled: true
        GlyphTile { x: root.dp(root.lay.pos[1].x); y: root.dp(root.lay.pos[1].y); text: root.hourStr.charAt(1); color: root.tintSoft }
      }
      Item {
        id: tileBPunch
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: stage.fringeBlur; autoPaddingEnabled: false }
        GlyphTile { x: root.dp(root.lay.pos[2].x); y: root.dp(root.lay.pos[2].y); text: root.minStr.charAt(0); color: "black" }
        GlyphTile { x: root.dp(root.lay.pos[3].x); y: root.dp(root.lay.pos[3].y); text: root.minStr.charAt(1); color: "black" }
      }
      MultiEffect {
        z: 1
        anchors.fill: parent
        source: tileBFace
        maskSource: tileBPunch
        maskEnabled: true
        maskInverted: true
        maskThresholdMin: 0.08
        maskSpreadAtMin: 0.25
      }

      // Digit 2 punched by 3.
      Item {
        id: tileCFace
        anchors.fill: parent
        visible: false
        layer.enabled: true
        GlyphTile { x: root.dp(root.lay.pos[2].x); y: root.dp(root.lay.pos[2].y); text: root.minStr.charAt(0); color: root.tintBold }
      }
      Item {
        id: tileCPunch
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: stage.fringeBlur; autoPaddingEnabled: false }
        GlyphTile { x: root.dp(root.lay.pos[3].x); y: root.dp(root.lay.pos[3].y); text: root.minStr.charAt(1); color: "black" }
      }
      MultiEffect {
        z: 2
        anchors.fill: parent
        source: tileCFace
        maskSource: tileCPunch
        maskEnabled: true
        maskInverted: true
        maskThresholdMin: 0.08
        maskSpreadAtMin: 0.25
      }

      // Digit 3 on top.
      GlyphTile {
        z: 3
        x: root.dp(root.lay.pos[3].x)
        y: root.dp(root.lay.pos[3].y)
        text: root.minStr.charAt(1)
        color: root.tintSoft
      }

      // Horizontal colon dots.
      Column {
        z: 4
        visible: !root.lay.vertical
        x: root.dp(root.lay.colonX)
        y: root.dp(root.lay.pos[0].y + root.lay.tileH / 2) - height / 2
        spacing: root.dp(root.lay.colonGap)
        Rectangle { width: root.dp(root.lay.colonDotSize); height: width; radius: width / 2; color: root.tintBold }
        Rectangle { width: root.dp(root.lay.colonDotSize); height: width; radius: width / 2; color: root.tintBold }
      }

      // 12-hour meridian.
      MText {
        z: 4
        visible: Sys.h12
        x: root.dp(root.lay.meridianX)
        y: root.lay.vertical ? root.dp(root.lay.meridianYOffset) : root.dp(root.lay.meridianYOffset) - height
        text: root.apStr
        color: root.tintSoft
        font.family: root.useClockFont ? Tk.clock : Tk.sans
        font.pointSize: root.pt(root.lay.meridianSize)
        weight: Font.Bold
        axes: root.useClockFont ? ({}) : ({ "wght": 800, "opsz": 72 })
        renderType: Text.QtRendering
      }

      // Optional date.
      MText {
        z: 4
        visible: root.showDate
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        y: parent.height - height - Math.max(1, root.dp(2))
        text: root.dateStr
        color: root.tintSoft
        font.family: Tk.sans
        font.pointSize: root.pt(20)
        weight: Font.DemiBold
        renderType: Text.QtRendering
      }
    }
  }
}
