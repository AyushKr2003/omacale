import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../../.."

// The fork's widgets/ResourcesWidget.qml, on Sys. Polls only while the card
// is on screen and not hidden behind windows.
Item {
  id: root
  property var card
  readonly property bool hasGpu: Sys.gpuType !== "none"
  readonly property string fillStyle: card && card.entry.options && card.entry.options.fillStyle === "ring" ? "ring" : "shape"
  readonly property string focusKey: {
    const k = card && card.entry.options ? card.entry.options.focusMetric : "cpu"
    return ["cpu", "ram", "gpu", "disk"].indexOf(k) >= 0 ? k : "cpu"
  }
  readonly property var metrics: {
    if (!card) return []
    if (card.size === "1x1") return [focusKey]
    if (card.size === "1x2") return ["cpu", "ram"]
    if (card.size === "2x1") return hasGpu ? ["cpu", "ram", "gpu"] : ["cpu", "ram", "disk"]
    return hasGpu ? ["cpu", "ram", "gpu", "disk"] : ["cpu", "ram", "disk", "bat"]
  }
  readonly property var dev: UPower.displayDevice
  readonly property bool laptop: !!dev && dev.isLaptopBattery
  readonly property real batPct: laptop ? Math.max(0, Math.min(1, dev.percentage)) : 1

  property bool held: false
  readonly property bool want: !!card && !!card.host && card.host.shown && visible && !GameMode.enabled
  onWantChanged: syncHold()
  function syncHold() {
    if (want === held) return
    held = want
    Sys.resourcesWanted += want ? 1 : -1
  }
  Component.onCompleted: syncHold()
  Component.onDestruction: if (held) { held = false; Sys.resourcesWanted -= 1 }

  function clamp01(v) { return isNaN(v) ? 0 : Math.max(0, Math.min(1, v)) }
  function labelOf(k) { return k === "cpu" ? "CPU" : k === "ram" ? "Memory" : k === "gpu" ? "GPU" : k === "disk" ? "Storage" : "Battery" }
  function shapeOf(k) { return k === "cpu" ? "sunny" : k === "ram" ? "cookie6" : k === "gpu" ? "softBurst" : k === "disk" ? "cookie9" : "puffy" }
  function colorOf(k) {
    if (k === "ram") return Colours.m3secondary
    if (k === "gpu") return Colours.m3tertiary
    if (k === "bat") return laptop && batPct <= 0.2 ? Colours.m3error : Colours.m3tertiary
    return Colours.m3primary
  }
  function onColorOf(k) {
    if (k === "ram") return Colours.m3onSecondary
    if (k === "gpu") return Colours.m3onTertiary
    if (k === "bat") return laptop && batPct <= 0.2 ? Colours.m3onError : Colours.m3onTertiary
    return Colours.m3onPrimary
  }
  function ratioOf(k) {
    if (k === "cpu") return clamp01(Sys.cpu)
    if (k === "ram") return clamp01(Sys.mem)
    if (k === "gpu") return clamp01(Sys.gpu)
    if (k === "disk") return clamp01(Sys.disk)
    return batPct
  }
  function detailOf(k) {
    if (k === "cpu") return Sys.cpuTemp > 0 ? Math.round(Sys.cpuTemp) + "°C" : (Sys.cpuName || "Processor")
    if (k === "ram") return Sys.memTotalGb > 0 ? Sys.fmtUsage(Sys.memUsedGb * 1073741824, Sys.memTotalGb * 1073741824) : "--"
    if (k === "gpu") return Sys.gpuSleeping ? "Sleeping" : Sys.gpuTemp > 0 ? Math.round(Sys.gpuTemp) + "°C" : (Sys.gpuName || "Graphics")
    if (k === "disk") return Sys.primaryDisk ? Sys.fmtUsage(Sys.primaryDisk.used, Sys.primaryDisk.total) : "/"
    return laptop ? Math.round(batPct * 100) + "%" : "AC"
  }

  component Line: MText { property real f: 1; Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small, f) }
  component Gauge: Item {
    id: gauge
    property string kind: "cpu"
    property real side: 60
    property real len: Math.max(Tk.px(28), root.card.px(side))
    readonly property real ratio: root.ratioOf(kind)
    readonly property color accent: root.colorOf(kind)
    readonly property bool shapedFill: root.fillStyle === "shape" && !GameMode.enabled
    implicitWidth: len
    implicitHeight: implicitWidth
    MShape {
      id: maskShape
      visible: gauge.shapedFill
      anchors.fill: parent
      implicitSize: gauge.implicitWidth
      shape: root.shapeOf(gauge.kind)
      color: root.card.innerStrong
    }
    Item {
      visible: gauge.shapedFill
      anchors.fill: maskShape
      layer.enabled: gauge.shapedFill
      layer.effect: ShaderMaskEffect { maskItem: maskShape }
      Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.max(0, Math.round(parent.height * gauge.ratio))
        color: Qt.alpha(gauge.accent, root.card.material ? 0.88 : 0.72)
        Behavior on height { Anim {} }
      }
    }
    CircularProgress {
      visible: !gauge.shapedFill
      anchors.fill: parent
      implicitSize: gauge.implicitWidth
      strokeWidth: Math.max(3, Math.round(gauge.implicitWidth * 0.11))
      value: gauge.ratio
      fgColour: gauge.accent
      bgColour: root.card.track
    }
    MText {
      anchors.centerIn: parent
      text: Math.round(gauge.ratio * 100) + "%"
      font.family: Tk.clock
      font.pointSize: Math.max(8, Math.round(gauge.len / Tk.uiScale * 0.24)) * Tk.fontScale
      axes: ({})
      weight: Font.Bold
      color: gauge.shapedFill && gauge.ratio > 0.55 ? root.onColorOf(gauge.kind) : Colours.m3onSurface
    }
  }
  component MeterCard: Rectangle {
    id: box
    property string kind
    property real side: 58
    property real token: Tk.label.medium
    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumWidth: 0
    radius: root.card.rounding(Tk.rounding.large)
    color: root.card.inner
    border.width: 1
    border.color: root.card.innerRim
    ColumnLayout {
      anchors.fill: parent
      anchors.margins: root.card.gap(Tk.padding.small)
      spacing: root.card.px(3)
      Item { Layout.fillHeight: true }
      Gauge { Layout.alignment: Qt.AlignHCenter; kind: box.kind; side: box.side }
      Line { horizontalAlignment: Text.AlignHCenter; text: root.labelOf(box.kind); font.pointSize: root.card.pt(box.token, 0.94); weight: Font.Bold }
      Line { f: 0.88; horizontalAlignment: Text.AlignHCenter; text: root.detailOf(box.kind); color: Colours.m3onSurfaceVariant }
      Item { Layout.fillHeight: true }
    }
  }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "1x2" ? wide : root.card.size === "2x1" ? tall : root.card.size === "2x2" ? big : root.card.size === "1x3" ? strip : tile
  }

  Component {
    id: tile
    Item {
      ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        spacing: root.card.px(4)
        // Shrunk to leave the label its line in a pointed shape.
        Gauge { Layout.alignment: Qt.AlignHCenter; kind: root.focusKey; len: Math.max(Tk.px(36), Math.min(root.card.px(root.card.shaped ? 64 : 74), root.card.room - root.card.px(22))) }
        Line { f: 0.86; horizontalAlignment: Text.AlignHCenter; text: root.labelOf(root.focusKey) + " · " + root.detailOf(root.focusKey); weight: Font.DemiBold; color: Colours.m3onSurfaceVariant }
      }
    }
  }
  Component {
    id: wide
    RowLayout {
      spacing: root.card.gap(Tk.spacing.medium)
      Repeater { model: root.metrics; MeterCard { required property string modelData; kind: modelData; side: 62 } }
    }
  }
  Component {
    id: tall
    ColumnLayout {
      spacing: root.card.gap(Tk.spacing.small)
      CardHeader { card: root.card; icon: "monitoring"; title: "System" }
      Repeater {
        model: root.metrics
        Rectangle {
          id: row
          required property string modelData
          Layout.fillWidth: true
          Layout.fillHeight: true
          Layout.minimumWidth: 0
          radius: root.card.rounding(Tk.rounding.large)
          color: root.card.inner
          border.width: 1
          border.color: root.card.innerRim
          RowLayout {
            anchors.fill: parent
            anchors.margins: root.card.px(8)
            spacing: root.card.px(8)
            Gauge { kind: row.modelData; side: 44 }
            ColumnLayout {
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              spacing: 0
              Line { text: root.labelOf(row.modelData); font.pointSize: root.card.pt(Tk.label.medium, 0.92); weight: Font.Bold }
              Line { f: 0.86; text: row.modelData === "ram" ? Sys.memUsedGb.toFixed(1) + " GiB" : row.modelData === "disk" && Sys.primaryDisk ? Sys.fmtBytes(Sys.primaryDisk.used) : root.detailOf(row.modelData); color: Colours.m3onSurfaceVariant }
            }
          }
        }
      }
    }
  }
  Component {
    id: big
    ColumnLayout {
      spacing: root.card.gap(Tk.spacing.small)
      CardHeader { card: root.card; icon: "monitoring"; title: Sys.hostname || "Resources" }
      GridLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        columns: 2
        rowSpacing: root.card.gap(Tk.spacing.small)
        columnSpacing: root.card.gap(Tk.spacing.small)
        Repeater { model: root.metrics; MeterCard { required property string modelData; kind: modelData } }
      }
    }
  }
  Component {
    id: strip
    RowLayout {
      spacing: root.card.gap(Tk.spacing.small)
      Repeater { model: root.metrics; MeterCard { required property string modelData; kind: modelData; side: 60; token: Tk.label.small } }
    }
  }
}
