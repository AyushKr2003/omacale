import QtQuick
import QtQuick.Layouts
import "../../.."

// Settings › Taskbar › Status icons: every peripheral battery UPower reports,
// with a switch that writes bar.peripheralBatteryExcluded (mirrors TrayIcons).
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last

  readonly property var items: Peripherals.all
  readonly property var excluded: Config.o.bar.peripheralBatteryExcluded || []
  // Excluded keys whose device isn't connected now, kept so they can be
  // brought back without reconnecting it.
  readonly property var offline: Array.from(excluded).filter(e => !items.some(d => e === d.model || e === d.nativePath))

  function keyOf(d) { return d.model || d.nativePath }

  function setExcluded(d, on) {
    const key = keyOf(d)
    if (!key) return
    const l = Array.from(excluded).filter(e => e && e !== d.model && e !== d.nativePath)
    Config.set("bar.peripheralBatteryExcluded", on ? l.concat([key]) : l)
  }

  function includeKey(key) {
    Config.set("bar.peripheralBatteryExcluded", Array.from(excluded).filter(e => e !== key))
  }

  spacing: Tk.spacing.extraSmall / 2

  MText {
    Layout.fillWidth: true
    Layout.bottomMargin: Tk.spacing.small
    visible: root.items.length === 0 && root.offline.length === 0
    text: "No peripheral batteries detected."
    color: Colours.m3outline
    wrapMode: Text.WordWrap
  }

  Repeater {
    id: rep
    model: root.items

    ConnectedRect {
      id: devRow
      required property var modelData
      required property int index
      readonly property bool isExcluded: Peripherals.isExcluded(modelData)
      Layout.fillWidth: true
      first: index === 0
      last: index === rep.count - 1 && root.offline.length === 0
      implicitHeight: dr.implicitHeight + Tk.padding.medium * 2

      StateLayer { onClicked: root.setExcluded(devRow.modelData, !devRow.isExcluded) }
      RowLayout {
        id: dr
        anchors.fill: parent
        anchors.margins: Tk.padding.medium
        anchors.leftMargin: Tk.padding.largeIncreased
        anchors.rightMargin: Tk.padding.largeIncreased
        spacing: Tk.spacing.medium
        MIcon {
          text: Peripherals.typeIcon(devRow.modelData)
          size: Tk.iconSize.medium
          color: devRow.isExcluded ? Colours.m3outline : Peripherals.isLow(devRow.modelData) ? Colours.m3error : Colours.m3onSurfaceVariant
          opacity: devRow.isExcluded ? 0.4 : 1
        }
        RowLabel {
          Layout.fillWidth: true
          text: Peripherals.label(devRow.modelData)
          subtext: Math.round(devRow.modelData.percentage * 100) + "%" + (Peripherals.isCharging(devRow.modelData) ? " · Charging" : "")
        }
        MSwitch {
          inRow: true
          checked: !devRow.isExcluded
          onToggled: c => root.setExcluded(devRow.modelData, !c)
        }
      }
    }
  }

  // Excluded devices that aren't connected right now.
  Repeater {
    id: offRep
    model: root.offline

    ConnectedRect {
      id: offRow
      required property string modelData
      required property int index
      Layout.fillWidth: true
      first: index === 0 && rep.count === 0
      last: index === offRep.count - 1
      implicitHeight: or.implicitHeight + Tk.padding.medium * 2

      StateLayer { onClicked: root.includeKey(offRow.modelData) }
      RowLayout {
        id: or
        anchors.fill: parent
        anchors.margins: Tk.padding.medium
        anchors.leftMargin: Tk.padding.largeIncreased
        anchors.rightMargin: Tk.padding.largeIncreased
        spacing: Tk.spacing.medium
        MIcon { text: "visibility_off"; size: Tk.iconSize.medium; color: Colours.m3outline }
        RowLabel { Layout.fillWidth: true; text: offRow.modelData; subtext: "Hidden · not connected" }
        MSwitch { inRow: true; checked: false; onToggled: root.includeKey(offRow.modelData) }
      }
    }
  }
}
