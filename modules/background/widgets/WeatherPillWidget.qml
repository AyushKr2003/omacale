import QtQuick
import QtQuick.Layouts
import "../../.."

// The fork's widgets/WeatherPill.qml, on Sys's weather.
Item {
  id: root
  property var card
  readonly property var days: Sys.forecast || []
  readonly property bool ready: days.length > 0
  function deg(t) { return t === undefined || t === null ? "--°" : Math.round(t) + "°" }
  readonly property string range: ready ? deg(days[0].max) + " / " + deg(days[0].min) : ""

  Loader {
    anchors.fill: parent
    anchors.leftMargin: root.card ? root.card.px(12) : 0
    anchors.rightMargin: root.card ? root.card.px(16) : 0
    sourceComponent: !root.card ? null : pill
  }

  Component {
    id: pill
    RowLayout {
      spacing: root.card.px(8)
      MShape {
        implicitSize: root.card.px(42)
        shape: "cookie6"
        color: root.card.tone(Colours.m3primaryContainer)
        MIcon {
          anchors.centerIn: parent
          text: Sys.weatherIcon
          size: root.card.pt(Tk.iconSize.medium)
          color: Colours.m3onPrimaryContainer
        }
      }
      MText {
        Layout.fillWidth: root.card.size === "1x1"
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        text: Sys.temp
        font.family: Tk.clock
        font.pointSize: root.card.pt(Tk.headline.small)
        axes: ({})
        weight: Font.Bold
        fontSizeMode: root.card.size === "1x1" ? Text.Fit : Text.FixedSize
        minimumPointSize: root.card.pt(Tk.label.small)
        horizontalAlignment: root.card.size === "1x1" ? Text.AlignHCenter : Text.AlignLeft
        elide: Text.ElideRight
      }
      ColumnLayout {
        visible: root.card.size !== "1x1"
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        spacing: 0
        MText {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: Sys.weatherDesc
          font.pointSize: root.card.pt(Tk.label.medium)
          weight: Font.DemiBold
          elide: Text.ElideRight
          maximumLineCount: 1
        }
        MText {
          visible: root.ready
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: root.range
          font.pointSize: root.card.pt(Tk.label.small)
          color: Colours.m3onSurfaceVariant
          elide: Text.ElideRight
          maximumLineCount: 1
        }
      }
    }
  }
}
