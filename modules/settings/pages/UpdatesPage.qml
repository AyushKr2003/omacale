import QtQuick
import QtQuick.Layouts
import "../../.."

// The fork's nexus/pages/UpdatesPage.qml, for Omarchy's updates
// (UpdateService). Its own updater's commits, logs and snapshots aren't here:
// Omarchy updates in a terminal, and takes its own snapshots.
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  readonly property bool pending: UpdateService.available
  property real now: Date.now()
  Timer { interval: 30000; repeat: true; running: true; onTriggered: root.now = Date.now() }
  readonly property string ago: {
    if (!UpdateService.lastChecked) return "Never checked"
    const m = Math.floor(Math.max(0, Math.max(now, Date.now()) - UpdateService.lastChecked) / 60000)
    return "Checked " + (m < 1 ? "just now" : m < 60 ? m + "m ago" : m < 1440 ? Math.floor(m / 60) + "h ago" : Math.floor(m / 1440) + "d ago")
  }
  spacing: Tk.spacing.extraSmall / 2

  ConnectedRect {
    Layout.fillWidth: true
    first: true
    last: true
    implicitHeight: hero.implicitHeight + Tk.padding.extraLarge * 2
    RowLayout {
      id: hero
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Tk.padding.extraLarge
      spacing: Tk.spacing.large
      Rectangle {
        implicitWidth: Tk.px(48)
        implicitHeight: implicitWidth
        radius: width / 2
        color: UpdateService.failed ? Colours.m3errorContainer : root.pending ? Colours.m3primaryContainer : Colours.m3secondaryContainer
        MIcon {
          anchors.centerIn: parent
          fill: 1
          size: Tk.iconSize.large
          text: UpdateService.running ? "sync" : UpdateService.checking ? "manage_search" : UpdateService.failed ? "error" : root.pending ? "system_update" : "check_circle"
          color: UpdateService.failed ? Colours.m3onErrorContainer : root.pending ? Colours.m3onPrimaryContainer : Colours.m3onSecondaryContainer
        }
      }
      ColumnLayout {
        Layout.fillWidth: true
        spacing: Tk.spacing.extraSmall / 2
        MText {
          Layout.fillWidth: true
          text: UpdateService.running ? "Updating Omarchy..." : UpdateService.checking ? "Checking for updates..." : UpdateService.failed ? "Could not check for updates"
            : root.pending ? (UpdateService.lines.length === 1 ? "1 update available" : UpdateService.lines.length + " updates available")
            : UpdateService.lastChecked ? "Omarchy is up to date" : "Not checked yet"
          font.pointSize: Tk.title.medium
          weight: Font.Medium
          elide: Text.ElideRight
        }
        MText { Layout.fillWidth: true; text: root.ago; color: Colours.m3onSurfaceVariant; elide: Text.ElideRight }
      }
      IconTextButton {
        visible: !UpdateService.running
        disabled: UpdateService.checking
        icon: root.pending ? "download" : "refresh"
        text: root.pending ? "Update" : "Check now"
        onClicked: root.pending ? UpdateService.update() : UpdateService.refresh()
      }
      IconButton {
        visible: root.pending && !UpdateService.running
        type: "tonal"
        icon: "refresh"
        disabled: UpdateService.checking
        onClicked: UpdateService.refresh()
      }
    }
  }

  SectionHeader { visible: root.pending; row: ({ text: "Available" }) }
  Repeater {
    id: rep
    model: root.pending ? UpdateService.lines : []
    InfoRow {
      required property string modelData
      required property int index
      first: index === 0
      last: index === rep.count - 1
      icon: "deployed_code"
      label: modelData
    }
  }

  SectionHeader { row: ({ text: "Shell" }) }
  RowButton {
    first: true
    last: true
    icon: "extension"
    text: "Omacale"
    subtext: "Version " + root.settings.version + ", updated with your plugins"
    trailingIcon: "chevron_right"
    onClicked: root.settings.go("plugins")
  }

  SectionHeader { row: ({ text: "Preferences" }) }
  RowToggle { Layout.fillWidth: true; first: true; settings: root.settings; row: root.row.search[0] }
  RowSelect { Layout.fillWidth: true; last: true; enabled: Config.o.updates.auto; opacity: enabled ? 1 : 0.38; settings: root.settings; row: root.row.search[1] }
}
