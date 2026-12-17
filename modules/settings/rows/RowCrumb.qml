import QtQuick
import "../../.."

// A search result's header: where its rows live ("Panels › Taskbar ›
// Workspaces › Visible icons"), drawn as SectionHeader. Each page in it opens
// that page; a section at the end opens its page scrolled to that section.
// Each part is also a stop of Settings' keyboard cursor (NavCursor): h/l walk
// the parts, Enter or Space opens one. No Caelestia original (Nexus search
// has no breadcrumbs).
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
        id: link
        // NavCursor's stop: `focused` is set while its cursor is here.
        property bool focused: false
        readonly property bool navTarget: true
        readonly property bool navCrumb: true
        function navActivate() { root.settings.openAt(part.modelData.pages, part.modelData.section || "", true) }
        text: part.modelData.label
        color: area.containsMouse || focused ? Colours.m3primary : Colours.m3onSurfaceVariant
        font.pointSize: Tk.label.medium
        weight: Font.Medium
        Behavior on color { CAnim {} }
        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.settings.openAt(part.modelData.pages, part.modelData.section || "", false)
        }
        FocusRing { target: link; shown: link.focused; innerRadius: Tk.rounding.small }
      }
    }
  }
}
