import QtQuick
import "../../.."

// A search result's header: where its rows live ("Panels › Taskbar ›
// Workspaces › Visible icons"), drawn as SectionHeader. Each page in it opens
// that page; a section at the end opens its page scrolled to that section.
// No Caelestia original (Nexus search has no breadcrumbs).
Row {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  topPadding: first ? 0 : Tk.spacing.largeIncreased - Tk.spacing.extraSmall / 2
  bottomPadding: Tk.spacing.extraSmall
  leftPadding: Tk.padding.small

  Repeater {
    model: root.row ? root.row.trail : []
    Row {
      id: part
      required property var modelData
      required property int index
      MText {
        visible: part.index > 0
        text: " › "
        color: Colours.m3onSurfaceVariant
        font.pointSize: Tk.label.medium
        weight: Font.Medium
      }
      MText {
        text: part.modelData.label
        color: area.containsMouse ? Colours.m3primary : Colours.m3onSurfaceVariant
        font.pointSize: Tk.label.medium
        weight: Font.Medium
        Behavior on color { CAnim {} }
        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.settings.openAt(part.modelData.pages, part.modelData.section || "")
        }
      }
    }
  }
}
