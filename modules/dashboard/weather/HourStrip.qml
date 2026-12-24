import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../.."
import "../../../core/WeatherMath.js" as WM

// Every hour as one continuous strip, scrolled by `scrollPos` (in hours). Only
// the columns near the viewport are built.
ColumnLayout {
  id: strip
  required property var entries
  required property real scrollPos
  required property int windowSize

  readonly property var temps: entries.map(e => e.temp)
  readonly property real colW: chart.width / windowSize
  readonly property var slot: WM.slots(scrollPos, windowSize, entries.length)
  readonly property int firstIdx: slot.first
  readonly property int slotCount: slot.count
  readonly property var visibleRange: WM.visibleRange(temps, scrollPos, windowSize)
  readonly property var scaleRange: WM.scaleRange(temps, scrollPos, windowSize)

  function xAt(i) { return colW * (i + 0.5) }
  function yAt(t) {
    const r = scaleRange.hi - scaleRange.lo
    return chart.padTop + chart.plotH * (1 - (r > 0 ? (t - scaleRange.lo) / r : 0.5))
  }
  function dayName(y, m, d) { return new Date(y, m - 1, d).toLocaleDateString(Qt.locale(), "ddd") }

  spacing: 0

  Item {
    id: chart
    readonly property real padTop: Tk.px(26)
    readonly property real padBottom: Tk.px(12)
    readonly property real plotH: height - padTop - padBottom
    readonly property string curvePath: WM.curvePath(strip.temps, strip.firstIdx, strip.slotCount, strip.xAt, strip.yAt)
    readonly property real firstX: strip.xAt(strip.firstIdx)
    readonly property real lastX: strip.xAt(strip.firstIdx + strip.slotCount - 1)

    Layout.fillWidth: true
    Layout.preferredHeight: Tk.px(120)

    Item {
      x: -strip.scrollPos * strip.colW
      width: strip.entries.length * strip.colW
      height: chart.height

      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          strokeWidth: 0
          fillGradient: LinearGradient {
            x1: 0; y1: 0; x2: 0; y2: chart.height
            GradientStop { position: 0; color: Qt.alpha(Colours.m3primary, 0.28) }
            GradientStop { position: 1; color: Qt.alpha(Colours.m3primary, 0) }
          }
          PathSvg { path: chart.curvePath ? chart.curvePath + " L " + chart.lastX + " " + chart.height + " L " + chart.firstX + " " + chart.height + " Z" : "" }
        }
      }
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          strokeWidth: Tk.px(3)
          strokeColor: Colours.m3primary
          fillColor: "transparent"
          capStyle: ShapePath.RoundCap
          joinStyle: ShapePath.RoundJoin
          PathSvg { path: chart.curvePath }
        }
      }

      Repeater {
        model: strip.slotCount
        Item {
          id: dot
          required property int index
          readonly property int dataIndex: strip.firstIdx + index
          readonly property var entry: strip.entries[dataIndex]
          readonly property bool isNow: dataIndex === 0
          readonly property bool isExtreme: entry !== undefined && (entry.temp === strip.visibleRange.hi || entry.temp === strip.visibleRange.lo)

          visible: entry !== undefined
          x: strip.xAt(dataIndex)
          y: strip.yAt(entry ? entry.temp : 0)

          Rectangle {
            anchors.centerIn: parent
            implicitWidth: dot.isExtreme ? Tk.px(12) : Tk.px(8)
            implicitHeight: implicitWidth
            radius: height / 2
            color: dot.isNow ? Colours.m3tertiary : Colours.m3primary
          }
          MText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: -height - Tk.px(8)
            text: dot.entry ? Sys.fmtTemp(dot.entry.temp).replace(/[CF]$/, "") : ""
            weight: Font.DemiBold
            color: dot.isNow ? Colours.m3tertiary : Colours.m3onSurface
          }
        }
      }
    }
  }

  Item {
    Layout.fillWidth: true
    Layout.topMargin: Tk.spacing.small
    implicitHeight: sizer.implicitHeight

    WeatherHourCell { id: sizer; opacity: 0; enabled: false; label: "00:00"; icon: "cloud"; precip: 100 }

    Item {
      x: -strip.scrollPos * strip.colW
      Repeater {
        model: strip.slotCount
        WeatherHourCell {
          id: cell
          required property int index
          readonly property int dataIndex: strip.firstIdx + index
          readonly property var entry: strip.entries[dataIndex]
          x: strip.xAt(dataIndex) - width / 2
          width: strip.colW
          // Faded out past the edge, where the card would cut the label.
          readonly property real place: dataIndex + 0.5 - strip.scrollPos
          opacity: Math.max(0, Math.min(1, 0.5 + place, 0.5 + strip.windowSize - place))
          now: dataIndex === 0
          midnight: WM.isMidnight(strip.entries, dataIndex)
          label: entry ? WM.hourLabel(strip.entries, dataIndex, Sys.h12, "Now", strip.dayName) : ""
          icon: entry ? Sys.weatherIconFor(entry.code, entry.day) : ""
          precip: entry ? (entry.rain || 0) : 0
        }
      }
    }
  }
}
