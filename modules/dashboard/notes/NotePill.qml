import QtQuick
import QtQuick.Layouts
import "../../.."

// The small pills on a to-do: its due date, that it repeats, its streak, when
// it resets. `kind` picks the colours.
Rectangle {
  id: root
  property string text: ""
  property string kind: ""       // overdue | today | tomorrow | habit | resets | (plain)
  property bool flame: false
  property bool burning: false
  readonly property color on: kind === "overdue" ? Colours.m3onError : kind === "today" ? Colours.m3onTertiary : kind === "tomorrow" ? Colours.m3onSecondary
    : kind === "habit" ? Colours.m3onTertiaryContainer : kind === "resets" ? Colours.m3secondary : Colours.m3onSurfaceVariant

  Layout.alignment: Qt.AlignVCenter
  implicitWidth: row.implicitWidth + Tk.px(12)
  implicitHeight: Tk.px(20)
  radius: height / 2
  color: kind === "overdue" ? Colours.m3error : kind === "today" ? Colours.m3tertiary : kind === "tomorrow" ? Colours.m3secondary
    : kind === "habit" ? Colours.m3tertiaryContainer : kind === "resets" ? Qt.alpha(Colours.m3secondary, 0.22) : Colours.m3surfaceContainerHighest
  Behavior on color { CAnim {} }

  HoverHandler { id: hover; enabled: root.flame }
  RowLayout {
    id: row
    anchors.centerIn: parent
    spacing: Tk.px(3)
    Loader {
      active: root.flame
      visible: active
      sourceComponent: StreakFlame { playing: root.burning || hover.hovered }
    }
    MText { text: root.text; color: root.on; font.pointSize: Tk.label.small }
  }
}
