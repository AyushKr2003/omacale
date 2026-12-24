import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../core/ClockModel.js" as CM

// Caelestia modules/background/DesktopClock.qml, extended with the fork's clock
// styles (clocks/*.qml, loaded by source so they need no qmldir lines). The
// classic style stays the default and keeps its existing look verbatim.
//
// One deliberate difference: Caelestia blurs the plate by sampling its own
// wallpaper item. Omarchy draws the wallpaper in another window, so the
// plate's blur is Hyprland's, on this window's layer (Bar.applyDesktopBlur),
// which costs Omacale no textures at all.
Item {
  id: root

  readonly property var cfg: Config.o.background.desktopClock
  readonly property var opts: cfg.options
  readonly property string clockStyle: CM.resolveStyle(cfg.style)

  property real clockScale: cfg.scale
  property bool covered: false
  readonly property bool invertColors: cfg.invertColors
  readonly property bool useLightSet: Colours.light ? !invertColors : invertColors
  readonly property color safePrimary: useLightSet ? Colours.m3primaryContainer : Colours.m3primary
  readonly property color safeSecondary: useLightSet ? Colours.m3secondaryContainer : Colours.m3secondary
  readonly property color safeTertiary: useLightSet ? Colours.m3tertiaryContainer : Colours.m3tertiary
  readonly property real bigSize: Tk.headline.medium * 3 * clockScale

  implicitWidth: styleLoader.item ? styleLoader.item.implicitWidth : (classicLoader.item ? classicLoader.item.implicitWidth : 0)
  implicitHeight: styleLoader.item ? styleLoader.item.implicitHeight : (classicLoader.item ? classicLoader.item.implicitHeight : 0)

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

  component ClockText: MText {
    property real size: Tk.body.large
    font.family: Tk.clock
    font.pointSize: size
    axes: ({})
  }

  Loader {
    id: styleLoader
    anchors.fill: parent
    active: root.clockStyle !== "classic"
    source: {
      switch (root.clockStyle) {
      case "cookie": return Qt.resolvedUrl("clocks/CookieClock.qml")
      case "pixel": return Qt.resolvedUrl("clocks/PixelClock.qml")
      case "stacked": return Qt.resolvedUrl("clocks/StackedClock.qml")
      case "smooth": return Qt.resolvedUrl("clocks/SmoothClock.qml")
      default: return ""
      }
    }
  }
  Binding { target: styleLoader.item; property: "clockScale"; value: root.clockScale; when: styleLoader.item !== null }
  Binding { target: styleLoader.item; property: "covered"; value: root.covered; when: styleLoader.item !== null }

  Loader {
    id: classicLoader
    anchors.fill: parent
    active: root.clockStyle === "classic"
    sourceComponent: classicComponent
  }

  Component {
    id: classicComponent

    Item {
      id: classicRoot

      readonly property bool showSeconds: !!root.opts.showSeconds
      readonly property bool showDate: root.opts.showDate !== false
      readonly property string colorRoleOpt: String(root.opts.colorRole || "")
      readonly property bool hasCustomRole: ["primary", "secondary", "tertiary", "onSurface", "inverseSurface"].indexOf(colorRoleOpt) >= 0
      readonly property color accentPrimary: hasCustomRole ? root.roleColour(CM.resolveRole(colorRoleOpt, "primary", root.invertColors)) : root.safePrimary
      readonly property color accentSecondary: hasCustomRole ? Qt.alpha(accentPrimary, 0.85) : root.safeSecondary
      readonly property color accentTertiary: hasCustomRole ? Qt.alpha(accentPrimary, 0.78) : root.safeTertiary

      implicitWidth: layout.implicitWidth + (Tk.padding.large * 4 * root.clockScale)
      implicitHeight: layout.implicitHeight + (Tk.padding.extraLargeIncreased * root.clockScale)

      SystemClock {
        id: clock
        precision: classicRoot.showSeconds && !root.covered && !GameMode.enabled ? SystemClock.Seconds : SystemClock.Minutes
      }

      ClockText {
        id: refSec
        visible: false
        text: ":88"
        size: Tk.headline.medium * 1.65 * root.clockScale
        weight: Font.Bold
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
          visible: root.cfg.background.enabled
          anchors.fill: parent
          radius: Tk.rounding.extraLarge * root.clockScale
          opacity: root.cfg.background.opacity
          color: Colours.palette.m3surface
        }

        RowLayout {
          id: layout

          anchors.centerIn: parent
          spacing: Tk.spacing.large * root.clockScale

          RowLayout {
            spacing: Tk.spacing.small

            ClockText {
              text: Sys.hour(clock.date)
              size: root.bigSize
              weight: Font.Bold
              color: classicRoot.accentPrimary
            }

            ClockText {
              text: ":"
              size: root.bigSize
              color: classicRoot.accentTertiary
              opacity: 0.8
              Layout.topMargin: -Tk.padding.large * 1.5 * root.clockScale
            }

            ClockText {
              text: Qt.formatTime(clock.date, "mm")
              size: root.bigSize
              weight: Font.Bold
              color: classicRoot.accentSecondary
            }

            ClockText {
              visible: classicRoot.showSeconds
              Layout.alignment: Qt.AlignBottom
              Layout.bottomMargin: Tk.padding.small * root.clockScale
              Layout.preferredWidth: Math.ceil(refSec.implicitWidth)
              horizontalAlignment: Text.AlignLeft
              text: ":" + Qt.formatTime(clock.date, "ss")
              size: Tk.headline.medium * 1.65 * root.clockScale
              weight: Font.Bold
              color: classicRoot.accentTertiary
            }

            ClockText {
              visible: Sys.h12
              Layout.alignment: Qt.AlignTop
              Layout.topMargin: Tk.padding.large * 1.4 * root.clockScale
              text: Qt.formatTime(clock.date, "AP")
              size: Tk.title.medium * root.clockScale
              color: classicRoot.accentSecondary
            }
          }

          Rectangle {
            visible: classicRoot.showDate
            Layout.fillHeight: true
            Layout.preferredWidth: Tk.px(4) * root.clockScale
            Layout.topMargin: Tk.spacing.large * root.clockScale
            Layout.bottomMargin: Tk.spacing.large * root.clockScale
            radius: Tk.rounding.full
            color: classicRoot.accentPrimary
            opacity: 0.8
          }

          ColumnLayout {
            visible: classicRoot.showDate
            spacing: 0

            ClockText {
              text: Qt.formatDate(clock.date, "MMMM").toUpperCase()
              size: Tk.title.medium * root.clockScale
              font.letterSpacing: 4
              weight: Font.Bold
              color: classicRoot.accentSecondary
            }

            ClockText {
              text: Qt.formatDate(clock.date, "dd")
              size: Tk.headline.medium * root.clockScale
              font.letterSpacing: 2
              weight: Font.Medium
              color: classicRoot.accentPrimary
            }

            ClockText {
              text: Qt.formatDate(clock.date, "dddd")
              size: Tk.body.large * root.clockScale
              font.letterSpacing: 2
              color: classicRoot.accentSecondary
            }
          }
        }
      }

      Behavior on implicitWidth { Anim { type: "standardSmall" } }
    }
  }

  Behavior on clockScale { Anim {} }
}
