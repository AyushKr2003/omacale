import QtQuick
import QtQuick.Layouts
import "../.."
import "../../core/WeatherMath.js" as WM

// The weather card at the top left of the lock (the fork's lock/WeatherInfo.qml
// with its weather/BriefInfo.qml and weather/Forecast.qml). Conditions, the
// temperature and the icon always; feels-like and today's high/low on a taller
// screen; the hourly forecast only on a very tall one (falling back to the
// daily row when an old cached answer lacks hourly entries).
Rectangle {
  id: root

  required property real rootHeight

  readonly property bool showDetails: rootHeight > Tk.sizes.lockWeatherDetailsHeight
  readonly property bool showForecast: rootHeight >= Tk.sizes.lockForecastHeight
  readonly property bool hasHourly: Sys.hourlyForecast.length > 0

  implicitHeight: {
    const base = brief.implicitHeight + Tk.padding.extraLarge
    if (showForecast)
      return base + Tk.spacing.largeIncreased + forecast.implicitHeight + Tk.padding.large * 2
    return base + Tk.padding.extraLarge
  }
  radius: Tk.rounding.extraLarge
  color: Colours.m3surfaceContainer

  // Whether the lock surface holding this card is on screen (LockUi.onScreen).
  required property bool onScreen

  // The lock is often the first thing on screen after a resume, so ask for a
  // refresh when it appears and keep Caelestia's 15 minute beat after that.
  // On `onScreen`, not on completion: this card is built at shell start
  // inside Omarchy's hidden lock preview, where "when it appears" is never.
  onOnScreenChanged: if (onScreen) Sys.weatherProbe.running = true
  Timer {
    running: root.onScreen
    repeat: true
    interval: 900000
    onTriggered: Sys.weatherProbe.running = true
  }

  ColumnLayout {
    id: brief

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    anchors.topMargin: Tk.padding.extraLarge

    spacing: Tk.spacing.extraSmall

    MText {
      Layout.alignment: Qt.AlignHCenter
      animate: true
      text: Sys.weatherDesc
      color: Colours.m3onSurfaceVariant
      font.pointSize: Tk.body.large
    }

    RowLayout {
      Layout.alignment: Qt.AlignHCenter
      spacing: Tk.spacing.medium

      MText {
        animate: true
        text: Sys.temp
        color: Colours.m3primary
        font.pointSize: Tk.headline.large * 1.5
        weight: Font.DemiBold
        axes: ({ "ROND": 25, "wdth": 80 })
      }

      MIcon {
        animate: true
        text: Sys.weatherIcon
        color: Colours.m3secondary
        size: Tk.headline.large * 1.5
      }
    }

    MText {
      Layout.alignment: Qt.AlignHCenter
      visible: root.showDetails
      animate: true
      text: `Feels like ${Sys.feelsLike}`
      color: Colours.m3onSurfaceVariant
      font.pointSize: Tk.body.large
    }

    MText {
      Layout.alignment: Qt.AlignHCenter
      visible: root.showDetails
      animate: true
      text: {
        const today = Sys.forecast[0]
        if (!today)
          return " "
        return `High ${Sys.fmtTemp(today.max)} • Low ${Sys.fmtTemp(today.min)}`
      }
      color: Colours.m3onSurfaceVariant
      font.pointSize: Tk.body.medium
    }
  }

  Loader {
    id: forecast

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.margins: Tk.padding.large

    active: root.showForecast
    asynchronous: true

    sourceComponent: Rectangle {
      color: Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)
      radius: Tk.rounding.extraLargeIncreased
      implicitHeight: header.implicitHeight + Tk.spacing.medium + items.implicitHeight + Tk.padding.largeIncreased * 2

      RowLayout {
        id: header

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Tk.padding.largeIncreased

        spacing: Tk.spacing.small

        MIcon {
          Layout.topMargin: Math.round(size * 0.12)
          text: root.hasHourly ? "schedule" : "calendar_month"
          size: Tk.iconSize.medium
          weight: Font.Medium
        }

        MText {
          text: root.hasHourly ? "Hourly forecast" : "Forecast"
          font.pointSize: Tk.title.medium
          weight: Font.Medium
        }
      }

      RowLayout {
        id: items

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tk.padding.largeIncreased
        anchors.margins: Tk.padding.large

        spacing: Tk.spacing.small

        Repeater {
          model: {
            const list = root.hasHourly ? Sys.hourlyForecast : Sys.forecast
            return Math.max(0, Math.min(Math.floor((items.width + items.spacing) / (Tk.sizes.lockForecastItemWidth + items.spacing)), list.length))
          }

          ColumnLayout {
            id: slot

            required property int index
            readonly property bool hourly: root.hasHourly
            readonly property var cond: (hourly ? Sys.hourlyForecast : Sys.forecast)[index]

            Layout.fillWidth: true
            spacing: Tk.spacing.extraSmall

            MShape {
              Layout.alignment: Qt.AlignHCenter
              implicitSize: temp.implicitHeight + Tk.padding.medium * 2
              shape: "cookie4"
              color: Qt.alpha(Colours.m3primary, slot.index === 0 ? 1 : 0)

              MText {
                id: temp

                anchors.centerIn: parent
                text: slot.cond ? Sys.fmtTemp(slot.hourly ? slot.cond.temp : slot.cond.max).replace(/°[CF]$/, "°") : "--°"
                color: slot.index === 0 ? Colours.m3onPrimary : Colours.m3onSurface
                font.pointSize: Tk.title.medium
                weight: Font.Medium
              }
            }

            MIcon {
              Layout.alignment: Qt.AlignHCenter
              text: slot.cond ? Sys.weatherIconFor(slot.cond.code, slot.hourly ? slot.cond.day : 1) : "cloud"
              color: Colours.m3secondary
              size: Tk.iconSize.large
            }

            MText {
              Layout.alignment: Qt.AlignHCenter
              visible: slot.hourly
              text: `${Math.round(WM.rainOf(slot.cond))}%`
              color: Colours.m3primary
            }

            MText {
              Layout.topMargin: Tk.spacing.extraSmall
              Layout.alignment: Qt.AlignHCenter
              text: {
                if (!slot.cond)
                  return ""
                if (slot.hourly)
                  return slot.index === 0 ? "Now" : WM.formatHour(WM.hourOf(slot.cond), Sys.h12)
                return slot.index === 0 ? "Today" : Qt.formatDateTime(new Date(slot.cond.date + "T12:00:00"), "ddd")
              }
              color: Colours.m3onSurfaceVariant
              font.pointSize: Tk.body.medium
            }
          }
        }
      }
    }
  }
}
