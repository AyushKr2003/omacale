import QtQuick
import QtQuick.Layouts
import "../../.."

// The fork's widgets/WeatherCard.qml, on Sys's weather.
Item {
  id: root
  property var card
  readonly property var days: Sys.forecast || []
  readonly property var hours: Sys.hourly || []
  readonly property bool ready: days.length > 0
  readonly property string wind: Sys.windSpeed + (Sys.imperial ? " mph" : " km/h")
  // Without the unit's letter, which is on the big figure.
  function deg(t) { return t === undefined || t === null ? "--°" : Math.round(t) + "°" }
  readonly property string range: ready ? deg(days[0].max) + " / " + deg(days[0].min) : ""
  function day(d, i) { return i === 0 ? "Today" : Qt.formatDate(new Date(d + "T12:00:00"), "ddd") }

  component Line: MText { property real f: 1; Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small, f) }
  component Temp: Line { property real big: 29; text: Sys.temp; font.family: Tk.clock; font.pointSize: root.card.digits(big, 12); axes: ({}); weight: Font.Bold }
  component Badge: MShape {
    property real side: 68
    implicitSize: root.card.px(side)
    shape: "puffy"
    color: root.card.tone(Colours.m3primaryContainer)
    MIcon { anchors.centerIn: parent; text: Sys.weatherIcon; size: root.card.pt(Tk.iconSize.extraLarge, 1.08 * parent.side / 70); color: Colours.m3onPrimaryContainer }
  }
  component Stat: Rectangle {
    property string icon
    property string text
    property color fill: root.card.inner
    property color on: Colours.m3onSurface
    Layout.fillWidth: true
    implicitHeight: root.card.px(24)
    radius: height / 2
    color: fill
    border.width: icon !== "" ? 1 : 0
    border.color: root.card.innerRim
    Row {
      anchors.centerIn: parent
      spacing: root.card.px(4)
      MIcon { visible: parent.parent.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.icon; size: root.card.pt(Tk.iconSize.small, 0.84); color: Colours.m3primary }
      MText { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.text; font.pointSize: root.card.pt(Tk.label.small, 0.88); weight: parent.parent.icon !== "" ? Font.Normal : Font.Bold; color: parent.parent.on }
    }
  }
  // A day or an hour: when, its icon, its temperature.
  component Slot: Rectangle {
    id: slot
    property string when
    property string icon
    property string text
    property bool first
    readonly property color on: first ? Colours.m3onPrimaryContainer : Colours.m3onSurface
    readonly property color dim: first ? Colours.m3onPrimaryContainer : Colours.m3onSurfaceVariant
    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumWidth: 0
    radius: root.card.rounding(Tk.rounding.medium)
    color: first ? root.card.tone(Colours.m3primaryContainer) : "transparent"
    Column {
      anchors.centerIn: parent
      spacing: root.card.px(3)
      MText { anchors.horizontalCenter: parent.horizontalCenter; text: slot.when; font.pointSize: root.card.pt(Tk.label.small, 0.86); weight: slot.first ? Font.Bold : Font.Medium; color: slot.dim }
      MIcon { anchors.horizontalCenter: parent.horizontalCenter; text: slot.icon; size: root.card.pt(Tk.iconSize.medium, 0.94); color: slot.on }
      MText { anchors.horizontalCenter: parent.horizontalCenter; text: slot.text; font.pointSize: root.card.pt(Tk.label.small, 0.82); color: slot.dim }
    }
  }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "1x2" ? wide : root.card.size === "2x2" ? big : root.card.size === "1x3" ? strip : tile
  }

  Component {
    id: tile
    Item {
      ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        spacing: Math.max(1, root.card.px(2))
        MIcon { Layout.alignment: Qt.AlignHCenter; text: Sys.weatherIcon; size: root.card.pt(Tk.iconSize.large, root.card.shaped ? 0.92 : 1); color: Colours.m3primary }
        Temp { big: root.card.shaped ? 25 : 29; horizontalAlignment: Text.AlignHCenter }
        Line { horizontalAlignment: Text.AlignHCenter; text: Sys.weatherDesc; font.pointSize: root.card.pt(Tk.label.medium, 0.86); weight: Font.Medium }
        Line { visible: root.ready; f: 0.82; horizontalAlignment: Text.AlignHCenter; text: root.range; color: Colours.m3onSurfaceVariant }
      }
    }
  }
  Component {
    id: wide
    RowLayout {
      spacing: root.card.px(12)
      Badge { side: 70 }
      ColumnLayout {
        spacing: root.card.px(2)
        Temp { big: 30 }
        Line { text: Sys.weatherDesc; font.pointSize: root.card.pt(Tk.label.medium, 0.96); weight: Font.DemiBold }
        Line { f: 0.88; text: Sys.city; color: Colours.m3onSurfaceVariant }
      }
      ColumnLayout {
        Layout.fillWidth: false
        Layout.preferredWidth: root.card.px(98)
        spacing: root.card.px(4)
        Stat { visible: root.ready; text: root.range; fill: root.card.tone(Colours.m3secondaryContainer); on: Colours.m3onSecondaryContainer }
        Stat { icon: "water_drop"; text: Sys.humidity + "%" }
        Stat { icon: "air"; text: root.wind }
      }
    }
  }
  Component {
    id: big
    ColumnLayout {
      spacing: root.card.px(10)
      RowLayout {
        spacing: root.card.px(4)
        MIcon { text: "location_on"; size: root.card.pt(Tk.iconSize.small); color: Colours.m3primary }
        Line { text: Sys.city || "Weather"; font.pointSize: root.card.pt(Tk.title.small); weight: Font.DemiBold }
      }
      RowLayout {
        spacing: root.card.px(12)
        Badge {}
        ColumnLayout {
          spacing: 1
          Temp { big: 34 }
          Line { text: Sys.weatherDesc; font.pointSize: root.card.pt(Tk.body.medium, 0.96); weight: Font.Medium }
          Line { visible: root.ready; f: 0.9; text: root.range; color: Colours.m3onSurfaceVariant }
        }
      }
      RowLayout {
        spacing: root.card.px(6)
        Stat { icon: "thermostat"; text: Sys.feelsLike }
        Stat { icon: "water_drop"; text: Sys.humidity + "%" }
        Stat { icon: "air"; text: root.wind }
      }
      Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: root.card.rounding(Tk.rounding.large)
        color: root.card.inner
        border.width: 1
        border.color: root.card.innerRim
        RowLayout {
          anchors.fill: parent
          anchors.margins: root.card.px(4)
          spacing: root.card.px(3)
          Repeater {
            model: root.days.slice(0, 4)
            Slot {
              required property var modelData
              required property int index
              first: index === 0
              when: root.day(modelData.date, index)
              icon: Sys.weatherIconFor(modelData.code, 1)
              text: root.deg(modelData.max) + "/" + root.deg(modelData.min)
            }
          }
        }
      }
    }
  }
  Component {
    id: strip
    RowLayout {
      spacing: root.card.px(12)
      Badge { side: 58 }
      ColumnLayout {
        Layout.fillWidth: false
        Layout.preferredWidth: root.card.px(100)
        spacing: 1
        Temp { big: 27 }
        Line { text: Sys.weatherDesc }
        Line { f: 0.88; text: Sys.city; color: Colours.m3onSurfaceVariant }
      }
      Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; Layout.margins: root.card.px(6); color: Qt.alpha(Colours.m3outlineVariant, 0.6) }
      RowLayout {
        spacing: root.card.px(3)
        Repeater {
          model: root.hours.slice(0, 6)
          Slot {
            required property var modelData
            required property int index
            first: index === 0
            when: index === 0 ? "Now" : Sys.h12 ? Qt.formatTime(new Date(modelData.time), "h ap") : Qt.formatTime(new Date(modelData.time), "HH")
            icon: Sys.weatherIconFor(modelData.code, modelData.day)
            text: root.deg(modelData.temp)
          }
        }
      }
    }
  }
}
