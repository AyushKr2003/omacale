import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../../.."
import "../../../core/ClockModel.js" as CM

// Port of the fork's modules/background/clocks/SmoothClock.qml.
// Differences: reads weather from Sys (Omacale's weather singleton), no
// wallpaper blur/frosted masked text (uses Omacale's optional plate), honours
// invertColors, and sizes from reference metrics to avoid jitter.
Item {
  id: root

  property real clockScale: 1.0
  property bool covered: false

  readonly property var cfg: Config.o.background.desktopClock
  readonly property var opts: cfg.options
  readonly property bool invert: cfg.invertColors
  readonly property bool showDateAndWeather: !!opts.showDateAndWeather
  readonly property bool showSeconds: !!opts.showSeconds
  readonly property bool showBg: cfg.background.enabled
  readonly property bool hasWeather: Sys.temp !== "--°"

  readonly property int padH: showBg ? Math.round(Tk.padding.largeIncreased * clockScale) : 0
  readonly property int padV: showBg ? Math.round(Tk.padding.large * clockScale) : 0
  readonly property real factor: Tk.uiScale * clockScale
  readonly property real sideWidth: Math.round(dp(230))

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

  readonly property color colTime: roleColour(CM.resolveRole(opts.timeColor, "onSurface", invert))
  readonly property color colMeta: roleColour(CM.resolveRole("onSurface", "onSurface", invert))

  readonly property string timeStr: CM.smoothTime(clock.date, Sys.h12, showSeconds)
  readonly property string refTimeStr: Sys.h12 ? (showSeconds ? "12:88:88 PM" : "12:88 PM") : (showSeconds ? "88:88:88" : "88:88")
  readonly property string dateStr: CM.formatDateShort(clock.date)

  implicitWidth: Math.ceil(refRow.implicitWidth) + padH * 2
  implicitHeight: Math.ceil(refRow.implicitHeight) + padV * 2

  SystemClock {
    id: clock
    precision: root.showSeconds && !root.covered && !GameMode.enabled ? SystemClock.Seconds : SystemClock.Minutes
  }

  component RoundText: MText {
    property real pxSize: 22
    property int wght: 600
    renderType: Text.QtRendering
    font.family: Tk.sans
    font.pointSize: root.pt(pxSize)
    weight: wght >= 700 ? Font.Bold : Font.DemiBold
    axes: ({ "wght": wght, "wdth": 100, "ROND": 100, "opsz": Math.min(144, Math.max(12, Math.round(root.pt(pxSize)))) })
  }

  // Invisible reference row keeps width and height stable as digits change.
  RowLayout {
    id: refRow
    visible: false
    spacing: root.dp(18)
    RoundText { id: refTime; text: root.refTimeStr; pxSize: 96; wght: 700 }
    ColumnLayout {
      visible: root.showDateAndWeather
      Layout.preferredWidth: root.sideWidth
      spacing: root.dp(4)
      RoundText { text: "Wed, Sep 30"; pxSize: 22; wght: 600 }
      RoundText { visible: root.hasWeather; text: "24°C"; pxSize: 22; wght: 600 }
    }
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

    RowLayout {
      anchors.centerIn: parent
      spacing: root.dp(18)

      RoundText {
        text: root.timeStr
        color: root.colTime
        pxSize: 96
        wght: 700
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: Math.ceil(refTime.implicitWidth)
        horizontalAlignment: Text.AlignHCenter
      }

      ColumnLayout {
        visible: root.showDateAndWeather
        Layout.preferredWidth: root.sideWidth
        Layout.maximumWidth: root.sideWidth
        Layout.alignment: Qt.AlignVCenter
        spacing: root.dp(4)

        RoundText {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          elide: Text.ElideRight
          text: root.dateStr
          color: root.colMeta
          pxSize: 22
          wght: 600
        }

        RowLayout {
          visible: root.hasWeather
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.dp(8)

          MIcon {
            text: Sys.weatherIcon
            fill: 1
            size: root.pt(17)
            color: root.colMeta
            Layout.alignment: Qt.AlignVCenter
          }

          RoundText {
            text: Sys.temp
            color: root.colMeta
            pxSize: 22
            wght: 600
            Layout.alignment: Qt.AlignVCenter
          }

          Rectangle {
            visible: Sys.weatherDesc !== ""
            width: Math.max(2, root.dp(6))
            height: width
            radius: width / 2
            color: root.colMeta
            Layout.alignment: Qt.AlignVCenter
          }

          RoundText {
            visible: Sys.weatherDesc !== ""
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideRight
            text: Sys.weatherDesc
            color: root.colMeta
            pxSize: 22
            wght: 600
            Layout.alignment: Qt.AlignVCenter
          }
        }
      }
    }
  }
}
