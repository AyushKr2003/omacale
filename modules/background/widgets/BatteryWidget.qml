import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../../.."

// The fork's widgets/BatteryWidget.qml, on Quickshell's UPower. Its GPU
// power, fan and HP Victus parts aren't here; without a laptop battery it
// says so.
Item {
  id: root
  property var card
  readonly property var dev: UPower.displayDevice
  readonly property bool laptop: !!dev && dev.isLaptopBattery
  readonly property real pct: laptop ? Math.max(0, Math.min(1, dev.percentage)) : 0
  readonly property int pctInt: Math.round(pct * 100)
  readonly property bool full: laptop && dev.state === UPowerDeviceState.FullyCharged
  readonly property bool charging: laptop && [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].indexOf(dev.state) >= 0
  readonly property real rate: laptop ? Math.abs(dev.changeRate || 0) : 0
  readonly property real secs: laptop ? (charging ? (dev.timeToFull || 0) : (dev.timeToEmpty || 0)) : 0
  readonly property bool low: laptop && pct < 0.2 && !charging
  readonly property bool live: !!card && !!card.host && card.host.shown && visible && !GameMode.enabled
  readonly property color accent: !laptop ? Colours.m3onSurfaceVariant : low ? Colours.m3error : charging ? Colours.m3tertiary : Colours.m3primary
  readonly property color container: !laptop ? Colours.m3secondaryContainer : low ? Colours.m3errorContainer : charging ? Colours.m3tertiaryContainer : Colours.m3primaryContainer
  readonly property color ink: !laptop ? Colours.m3onSecondaryContainer : low ? Colours.m3onErrorContainer : charging ? Colours.m3onTertiaryContainer : Colours.m3onPrimaryContainer
  readonly property string iconName: !laptop ? "battery_unknown" : full ? "battery_full" : charging ? "battery_charging_full" : low ? "battery_alert" : Sys.batteryIcon(pct, false)
  readonly property string statusText: !laptop ? "No battery" : full ? "Fully charged" : charging ? "Charging" : "On battery"
  readonly property string profile: PowerProfiles.profile === PowerProfile.Performance ? "Performance" : PowerProfiles.profile === PowerProfile.PowerSaver ? "Power saver" : "Balanced"
  function fmtDur(s) {
    if (!s || s < 60) return "--"
    const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60)
    return h > 0 ? h + "h " + m + "m" : m + "m"
  }

  component Line: MText { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small) }
  component Ring: Item {
    id: ring
    property real side: 68
    property real stroke: 5
    property real badgeRatio: 0.62
    implicitWidth: root.card.px(side)
    implicitHeight: implicitWidth
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    CircularProgress {
      anchors.fill: parent
      implicitSize: ring.implicitWidth
      strokeWidth: Math.max(3, root.card.px(ring.stroke))
      value: root.pct
      wavy: root.live && root.charging
      wavePaused: !wavy
      fgColour: root.accent
      bgColour: root.card.track
    }
    MShape {
      anchors.centerIn: parent
      implicitSize: Math.max(root.card.px(22), Math.round(ring.implicitWidth * ring.badgeRatio))
      shape: "cookie6"
      color: root.card.tone(root.container)
      MIcon { anchors.centerIn: parent; text: root.iconName; size: root.card.pt(Tk.iconSize.large * ring.side / 84); color: root.ink }
    }
  }
  component StatBox: Rectangle {
    id: box
    property string main
    property string caption
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    implicitHeight: root.card.px(52)
    radius: Tk.rounding.large
    color: root.card.inner
    border.width: 1
    border.color: root.card.innerRim
    ColumnLayout {
      anchors.centerIn: parent
      width: Math.max(0, parent.width - root.card.px(12))
      spacing: 1
      Line { horizontalAlignment: Text.AlignHCenter; text: box.main; font.pointSize: root.card.pt(Tk.label.large); weight: Font.Bold }
      Line { horizontalAlignment: Text.AlignHCenter; text: box.caption; color: Colours.m3onSurfaceVariant }
    }
  }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "1x2" ? wide : root.card.size === "2x2" ? big : tile
  }

  Component {
    id: tile
    Item {
      ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        spacing: root.card.px(3)
        Ring { Layout.alignment: Qt.AlignHCenter; side: root.card.shaped ? 60 : 68 }
        Line {
          horizontalAlignment: Text.AlignHCenter
          text: root.laptop ? root.pctInt + "%" : "No battery"
          font.family: root.laptop ? Tk.clock : Tk.sans
          font.pointSize: root.card.pt(root.laptop ? Tk.font(17) : Tk.label.medium)
          axes: root.laptop ? ({ "tnum": 1 }) : ({ "ROND": 25 })
          weight: Font.Bold
        }
        Line {
          // The pill lies on a slant and has no room for a third line.
          visible: root.laptop && root.card.shape !== "pill"
          horizontalAlignment: Text.AlignHCenter
          text: root.secs >= 60 ? root.fmtDur(root.secs) : root.statusText
          color: root.charging || root.low ? root.accent : Colours.m3onSurfaceVariant
        }
      }
    }
  }
  Component {
    id: wide
    RowLayout {
      spacing: root.card.px(14)
      Ring { side: 84; stroke: 6; badgeRatio: 0.6 }
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.px(6)
        RowLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.card.px(8)
          MText {
            Layout.fillWidth: !root.laptop
            Layout.minimumWidth: 0
            text: root.laptop ? root.pctInt + "%" : "No battery"
            font.family: root.laptop ? Tk.clock : Tk.sans
            font.pointSize: root.card.pt(root.laptop ? Tk.font(26) : Tk.title.medium)
            axes: root.laptop ? ({ "tnum": 1 }) : ({ "ROND": 25 })
            weight: Font.Bold
            elide: Text.ElideRight
          }
          Rectangle {
            visible: root.laptop
            Layout.maximumWidth: root.card.px(116)
            implicitWidth: Math.min(Layout.maximumWidth, chipText.implicitWidth + root.card.px(16))
            implicitHeight: root.card.px(22)
            radius: height / 2
            color: root.card.tone(root.container)
            MText {
              id: chipText
              anchors.centerIn: parent
              width: Math.min(implicitWidth, Math.max(0, parent.width - root.card.px(10)))
              horizontalAlignment: Text.AlignHCenter
              text: root.statusText
              font.pointSize: root.card.pt(Tk.label.small)
              weight: Font.DemiBold
              color: root.ink
              elide: Text.ElideRight
            }
          }
          Item { Layout.fillWidth: true }
        }
        MProgress {
          visible: root.laptop
          Layout.fillWidth: true
          implicitHeight: root.card.px(10)
          value: root.pct
          fgColour: root.accent
          bgColour: root.card.track
        }
        RowLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.card.px(8)
          MText {
            visible: root.laptop && root.rate > 0.1 && !root.full
            text: (root.charging ? "+" : "-") + root.rate.toFixed(1) + " W"
            font.pointSize: root.card.pt(Tk.label.small)
            color: root.accent
          }
          Line {
            text: !root.laptop ? root.profile : root.secs >= 60 ? (root.charging ? "Full in " + root.fmtDur(root.secs) : root.fmtDur(root.secs) + " left") : root.profile
            color: Colours.m3onSurfaceVariant
          }
        }
      }
    }
  }
  Component {
    id: big
    ColumnLayout {
      spacing: root.card.px(10)
      RowLayout {
        Layout.fillWidth: true
        spacing: root.card.px(6)
        MIcon { text: root.iconName; size: root.card.pt(Tk.iconSize.medium); color: root.accent }
        Line { text: "Battery"; font.pointSize: root.card.pt(Tk.title.small); weight: Font.DemiBold }
      }
      RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: root.card.px(14)
        Ring { side: 108; stroke: 7; badgeRatio: 0.61 }
        ColumnLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.card.px(4)
          Line {
            text: root.laptop ? root.pctInt + "%" : "No battery"
            font.family: root.laptop ? Tk.clock : Tk.sans
            font.pointSize: root.card.pt(root.laptop ? Tk.font(34) : Tk.title.large)
            axes: root.laptop ? ({ "tnum": 1 }) : ({ "ROND": 25 })
            weight: Font.Bold
          }
          Line { visible: root.laptop; text: root.statusText; font.pointSize: root.card.pt(Tk.title.small); weight: Font.DemiBold; color: root.accent }
          Line { text: root.profile; color: Colours.m3onSurfaceVariant }
        }
      }
      RowLayout {
        visible: root.laptop
        Layout.fillWidth: true
        spacing: root.card.px(6)
        StatBox { main: root.rate > 0.1 && !root.full ? (root.charging ? "+" : "-") + root.rate.toFixed(1) + " W" : "--"; caption: "Rate" }
        StatBox { main: root.fmtDur(root.secs); caption: root.charging ? "To full" : "Remaining" }
      }
    }
  }
}
