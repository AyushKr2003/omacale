import QtQuick
import QtQuick.Layouts
import "../.."
import "../../core/WeatherMath.js" as WM

// Caelestia dashboard "Weather" tab: city and date with sunrise/sunset, a
// big current-conditions pill, a one-line summary, three detail cards, and
// the forecast: 12 hours at a time, or 7 days.
Item {
  id: root
  property bool active: false
  // Kept here, not in the switch: the tab lives as long as the dashboard.
  property string view: "hourly"
  readonly property bool hasHours: Sys.hourly.length > 0
  readonly property bool hourlyShown: hasHours && view === "hourly"
  readonly property int windowSize: 12
  readonly property int step: 6
  readonly property int maxOffset: WM.maxOffset(Sys.hourly.length, windowSize)
  property int hourOffset: 0
  property real scrollPos: hourOffset
  Behavior on scrollPos { Anim { type: "emphasizedLarge" } }
  onMaxOffsetChanged: if (hourOffset > maxOffset) hourOffset = maxOffset
  property bool ready: false
  Component.onCompleted: Qt.callLater(() => root.ready = true)

  readonly property string summary: Sys.hourly.length > 0 && Sys.forecast.length > 0
    ? WM.summary(Sys.hourly, Sys.weatherDesc, Sys.forecast[0].max, new Date().getHours() < 17, Sys.fmtTemp, h => WM.formatHour(h, Sys.h12)) : ""
  onActiveChanged: if (active && Sys.forecast.length === 0) Sys.weatherProbe.running = true

  implicitWidth: Math.max(Tk.px(840), layout.implicitWidth)
  implicitHeight: layout.implicitHeight

  ColumnLayout {
    id: layout
    anchors.fill: parent
    spacing: Tk.spacing.medium

    RowLayout {
      Layout.leftMargin: Tk.padding.large
      Layout.rightMargin: Tk.padding.large
      Layout.fillWidth: true
      Column {
        spacing: Tk.spacing.extraSmall
        MText { text: Sys.city || "Loading..."; font.pointSize: Tk.font(28); weight: Font.DemiBold }
        MText { text: new Date().toLocaleDateString(Qt.locale(), "dddd, MMMM d"); color: Colours.m3onSurfaceVariant }
      }
      Item { Layout.fillWidth: true }
      Row {
        spacing: Tk.spacing.largeIncreased
        Stat { icon: "wb_twilight"; label: "Sunrise"; value: Sys.sunrise }
        Stat { icon: "bedtime"; label: "Sunset"; value: Sys.sunset }
      }
    }

    GlassCard {
      Layout.fillWidth: true
      implicitHeight: big.implicitHeight + Tk.padding.small
      radius: Tk.rounding.extraLarge * 2
      fill: Colours.m3surfaceContainer
      RowLayout {
        id: big
        anchors.centerIn: parent
        spacing: Tk.spacing.largeIncreased
        MIcon { Layout.alignment: Qt.AlignVCenter; text: Sys.weatherIcon; size: Tk.iconSize.extraLarge * 3; color: Colours.m3secondary; animate: true }
        ColumnLayout {
          Layout.alignment: Qt.AlignVCenter
          spacing: -Tk.spacing.small
          MText { text: Sys.temp; font.pointSize: Tk.font(28) * 2; weight: Font.Medium; color: Colours.m3primary }
          MText { Layout.leftMargin: Tk.padding.extraSmall; text: Sys.weatherDesc; font.pointSize: Tk.body.medium; color: Colours.m3onSurfaceVariant }
        }
      }
    }

    MText {
      Layout.fillWidth: true
      Layout.leftMargin: Tk.padding.large
      Layout.rightMargin: Tk.padding.large
      visible: text.length > 0
      horizontalAlignment: Text.AlignHCenter
      wrapMode: Text.WordWrap
      text: root.summary
      font.pointSize: Tk.body.medium
      color: Colours.m3onSurfaceVariant
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.medium
      Detail { icon: "water_drop"; label: "Humidity"; value: Sys.humidity + "%"; colour: Colours.m3secondary }
      Detail { icon: "thermostat"; label: "Feels like"; value: Sys.feelsLike; colour: Colours.m3primary }
      Detail { icon: "air"; label: "Wind"; value: Sys.windSpeed ? Sys.windSpeed + (Sys.imperial ? " mph" : " km/h") : "--"; colour: Colours.m3tertiary }
    }

    RowLayout {
      Layout.topMargin: Tk.spacing.small
      Layout.leftMargin: Tk.padding.medium
      Layout.rightMargin: Tk.padding.medium
      Layout.fillWidth: true
      visible: Sys.forecast.length > 0 || root.hasHours
      spacing: Tk.spacing.small
      MText { text: root.hourlyShown ? "Hourly forecast" : "7-day forecast"; font.pointSize: Tk.body.medium; weight: Font.DemiBold }
      WeatherArrow { visible: root.hourlyShown; icon: "chevron_left"; active: root.hourOffset > 0; onClicked: root.hourOffset = Math.max(0, root.hourOffset - root.step) }
      WeatherArrow { visible: root.hourlyShown; icon: "chevron_right"; active: root.hourOffset < root.maxOffset; onClicked: root.hourOffset = Math.min(root.maxOffset, root.hourOffset + root.step) }
      Item { Layout.fillWidth: true }
      WeatherSwitch {
        visible: root.hasHours
        options: [{ value: "hourly", label: "Hourly", icon: "schedule" }, { value: "daily", label: "7-Day", icon: "calendar_today" }]
        value: root.view
        onPicked: v => root.view = v
      }
    }

    Item {
      Layout.fillWidth: true
      implicitHeight: root.hourlyShown ? hourlyCard.implicitHeight : dailyRow.implicitHeight
      Behavior on implicitHeight { enabled: root.ready; Anim { type: "emphasizedLarge" } }

      GlassCard {
        id: hourlyCard
        anchors { left: parent.left; right: parent.right; top: parent.top }
        implicitHeight: hourStrip.implicitHeight + Tk.padding.medium * 2
        radius: Tk.rounding.large
        fill: Colours.m3surfaceContainer
        clip: true
        opacity: root.hourlyShown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { enabled: root.ready; Anim { type: "emphasizedLarge" } }
        WeatherHourStrip {
          id: hourStrip
          anchors { left: parent.left; right: parent.right; top: parent.top; margins: Tk.padding.medium }
          entries: Sys.hourly
          scrollPos: root.scrollPos
          windowSize: root.windowSize
        }
      }

      RowLayout {
        id: dailyRow
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: Tk.spacing.medium
        opacity: root.hourlyShown ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { enabled: root.ready; Anim { type: "emphasizedLarge" } }
        Repeater {
          model: Sys.forecast
          GlassCard {
            id: day
            required property int index
            required property var modelData
            readonly property date d: new Date(modelData.date + "T12:00:00")
            Layout.fillWidth: true
            implicitHeight: dayCol.implicitHeight + Tk.padding.medium * 2
            radius: Tk.rounding.large
            fill: Colours.m3surfaceContainer
            ColumnLayout {
              id: dayCol
              anchors.centerIn: parent
              spacing: Tk.spacing.small
              MText { Layout.alignment: Qt.AlignHCenter; text: day.index === 0 ? "Today" : day.d.toLocaleDateString(Qt.locale(), "ddd"); font.pointSize: Tk.body.medium; weight: Font.DemiBold; color: Colours.m3primary }
              MText { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: -Tk.spacing.extraSmall; text: day.d.toLocaleDateString(Qt.locale(), "MMM d"); opacity: 0.7; color: Colours.m3onSurfaceVariant }
              MIcon { Layout.alignment: Qt.AlignHCenter; text: Sys.weatherIconFor(day.modelData.code, 1); size: Tk.iconSize.extraLarge; color: Colours.m3secondary }
              MText { Layout.alignment: Qt.AlignHCenter; text: Math.round(day.modelData.min) + "° / " + Math.round(day.modelData.max) + "°"; weight: Font.DemiBold; color: Colours.m3tertiary }
            }
          }
        }
      }
    }
  }

  component Detail: GlassCard {
    id: det
    property string icon
    property string label
    property string value
    property color colour
    Layout.fillWidth: true
    Layout.preferredHeight: Tk.px(60)
    radius: Tk.rounding.medium
    fill: Colours.m3surfaceContainer
    Row {
      anchors.centerIn: parent
      spacing: Tk.spacing.medium
      MIcon { anchors.verticalCenter: parent.verticalCenter; text: det.icon; color: det.colour; size: Tk.iconSize.large }
      Column {
        anchors.verticalCenter: parent.verticalCenter
        MText { text: det.label; opacity: 0.7 }
        MText { text: det.value; weight: Font.DemiBold }
      }
    }
  }

  component Stat: Row {
    id: st
    property string icon
    property string label
    property string value
    spacing: Tk.spacing.small
    MIcon { text: st.icon; size: Tk.iconSize.extraLarge; color: Colours.m3tertiary }
    Column {
      MText { text: st.label; color: Colours.m3onSurfaceVariant }
      MText { text: st.value; weight: Font.DemiBold }
    }
  }
}
