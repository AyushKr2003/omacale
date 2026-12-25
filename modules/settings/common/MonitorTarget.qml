import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."

// The fork's nexus/navpane/MonitorTargetSelector.qml: what the settings apply
// to. Omacale's are for every screen; the ones a screen can have of its own
// are on Settings › Display › Bar and desktop, which picking a screen opens.
Rectangle {
  id: root
  property var settings
  readonly property string target: settings ? settings.targetScreen : ""
  readonly property bool global: target === ""

  implicitHeight: row.implicitHeight + Tk.padding.large * 2
  color: Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)
  radius: Tk.rounding.extraLarge
  Behavior on color { CAnim {} }

  RowLayout {
    id: row
    anchors.fill: parent
    anchors.margins: Tk.padding.large
    spacing: Tk.spacing.medium

    Rectangle {
      Layout.fillHeight: true
      implicitWidth: height
      radius: height / 2
      color: Colours.m3secondaryContainer
      MIcon {
        anchors.centerIn: parent
        text: root.global ? "globe" : "desktop_windows"
        size: Tk.iconSize.medium
        weight: Font.Medium
        color: Colours.m3onSecondaryContainer
      }
    }
    ColumnLayout {
      Layout.fillWidth: true
      spacing: 0
      MText {
        Layout.fillWidth: true
        text: root.global ? "Global Config" : "Monitor: " + root.target
        font.pointSize: Tk.body.medium
        elide: Text.ElideRight
      }
      MText {
        Layout.fillWidth: true
        text: root.global ? "Applies to all monitors" : "Per-monitor overrides"
        color: Colours.m3onSurfaceVariant
        font.pointSize: Tk.label.small
        elide: Text.ElideRight
      }
    }
    SelectPill {
      settings: root.settings
      value: root.target
      options: [{ value: "", label: "Global", icon: "globe" }]
        .concat(Quickshell.screens.map(s => ({ value: s.name, label: s.name, icon: "desktop_windows" })))
      onPicked: v => root.settings.chooseScreen(v)
    }
  }
}
