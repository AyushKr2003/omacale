import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../../.."
import "../../../core/ClockModel.js" as CM

// Port of the fork's modules/background/clocks/StackedClock.qml.
// Differences: no wallpaper blur/frosted masked text (uses Omacale's optional
// background plate), honours invertColors, and sizes from reference strings so
// digits changing do not jitter the window.
Item {
  id: root

  property real clockScale: 1.0
  property bool covered: false

  readonly property var cfg: Config.o.background.desktopClock
  readonly property var opts: cfg.options
  readonly property bool invert: cfg.invertColors
  readonly property bool showDate: !!opts.showDate
  readonly property bool showSeconds: !!opts.showSeconds
  readonly property bool showBg: cfg.background.enabled

  readonly property int timeWght: CM.weightValue(opts.weight)
  readonly property int labelWght: CM.weightValue(opts.labelFontWeight)
  readonly property real timePx: Math.max(36, Math.min(160, Number(opts.fontSize) || 84))
  readonly property real labelPx: Math.max(16, Math.min(96, Number(opts.labelFontSize) || 42))
  readonly property int alignMode: opts.alignment === "center" ? Qt.AlignHCenter : (opts.alignment === "right" ? Qt.AlignRight : Qt.AlignLeft)

  readonly property int padH: showBg ? Math.round(Tk.padding.largeIncreased * clockScale) : 0
  readonly property int padV: showBg ? Math.round(Tk.padding.large * clockScale) : 0
  readonly property real factor: Tk.uiScale * clockScale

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

  readonly property color colTime: roleColour(CM.resolveRole(opts.timeColor, "primary", invert))
  readonly property color colLabel: roleColour(CM.resolveRole(opts.labelColor, "onSurface", invert))

  readonly property string dayName: CM.dayShortLower(clock.date)
  readonly property string dayOrd: CM.ordinal(clock.date.getDate())
  readonly property string timeStr: CM.stackedTime(clock.date, Sys.h12, showSeconds)
  readonly property string apStr: CM.meridian(clock.date.getHours())

  implicitWidth: Math.ceil(refCol.implicitWidth) + padH * 2
  implicitHeight: Math.ceil(refCol.implicitHeight) + padV * 2

  SystemClock {
    id: clock
    precision: root.showSeconds && !root.covered && !GameMode.enabled ? SystemClock.Seconds : SystemClock.Minutes
  }

  component StackedText: MText {
    property real pxSize: 42
    property int wght: 500
    renderType: Text.QtRendering
    font.family: Tk.sans
    font.pointSize: root.pt(pxSize)
    weight: wght >= 700 ? Font.Bold : (wght >= 500 ? Font.Medium : (wght >= 400 ? Font.Normal : Font.Light))
    axes: ({ "wght": wght, "wdth": 100, "opsz": Math.min(144, Math.max(12, Math.round(root.pt(pxSize)))) })
  }

  // Invisible reference column keeps the window dimensions stable.
  ColumnLayout {
    id: refCol
    visible: false
    spacing: 0
    StackedText { visible: root.showDate; text: "wed"; pxSize: root.labelPx; wght: root.labelWght }
    StackedText { visible: root.showDate; text: "00th"; pxSize: root.timePx; wght: root.labelWght; Layout.topMargin: -root.dp(root.timePx * 0.2) }
    StackedText { text: root.showSeconds ? "88:88:88" : "88:88"; pxSize: root.timePx; wght: root.timeWght; Layout.topMargin: root.showDate ? -root.dp(root.timePx * 0.22) : 0 }
    StackedText { visible: Sys.h12; text: "PM"; pxSize: root.labelPx + 6; wght: root.labelWght; Layout.topMargin: -root.dp(root.labelPx * 0.3) }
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

    ColumnLayout {
      anchors.centerIn: parent
      width: Math.ceil(refCol.implicitWidth)
      spacing: 0

      StackedText {
        visible: root.showDate
        text: root.dayName
        color: root.colLabel
        opacity: 0.8
        pxSize: root.labelPx
        wght: root.labelWght
        Layout.alignment: root.alignMode
      }

      StackedText {
        visible: root.showDate
        text: root.dayOrd
        color: root.colLabel
        pxSize: root.timePx
        wght: root.labelWght
        Layout.alignment: root.alignMode
        Layout.topMargin: -root.dp(root.timePx * 0.2)
      }

      StackedText {
        text: root.timeStr
        color: root.colTime
        pxSize: root.timePx
        wght: root.timeWght
        Layout.alignment: root.alignMode
        Layout.topMargin: root.showDate ? -root.dp(root.timePx * 0.22) : 0
      }

      StackedText {
        visible: Sys.h12
        text: root.apStr
        color: root.colLabel
        opacity: 0.8
        pxSize: root.labelPx + 6
        wght: root.labelWght
        Layout.alignment: root.alignMode
        Layout.topMargin: -root.dp(root.labelPx * 0.3)
      }
    }
  }
}
