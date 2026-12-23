import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/NotesModel.js" as M

// The fork's TodoDatePicker.qml: the dashboard's calendar, to pick a day from.
Rectangle {
  id: root
  property string value: ""      // yyyy-MM-dd, or none
  property date month: new Date()
  signal picked(string day)
  signal cancelled()

  onVisibleChanged: if (visible) month = new Date()
  function step(n) { month = new Date(month.getFullYear(), month.getMonth() + n, 1) }

  implicitWidth: Tk.px(320)
  implicitHeight: col.implicitHeight + Tk.padding.medium * 2
  radius: Tk.rounding.medium
  color: Colours.m3surfaceContainerHigh
  border.width: 1
  border.color: Qt.alpha(Colours.m3outlineVariant, 0.4)

  WheelHandler { onWheel: e => root.step(e.angleDelta.y > 0 ? -1 : 1) }

  component Nav: IconButton { type: "text"; iconSize: Tk.iconSize.small; iconWeight: Font.Bold; padding: Tk.padding.small }

  ColumnLayout {
    id: col
    anchors.fill: parent
    anchors.margins: Tk.padding.medium
    spacing: Tk.spacing.extraSmall

    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.extraSmall
      Nav { icon: "chevron_left"; onClicked: root.step(-1) }
      Item {
        Layout.fillWidth: true
        implicitHeight: label.implicitHeight + Tk.padding.extraSmall * 2
        StateLayer { color: Colours.m3primary; radius: height / 2; onClicked: root.month = new Date() }
        MText {
          id: label
          anchors.centerIn: parent
          text: Qt.formatDate(root.month, "MMMM yyyy")
          color: Colours.m3primary
          font.pointSize: Tk.title.small
          font.capitalization: Font.Capitalize
          weight: Font.Medium
        }
      }
      Nav { icon: "chevron_right"; onClicked: root.step(1) }
      Nav { icon: "close"; onClicked: root.cancelled() }
    }

    Row {
      id: names
      readonly property int first: Qt.locale().firstDayOfWeek
      Repeater {
        model: 7
        MText {
          required property int index
          readonly property int weekday: (names.first + index) % 7
          width: days.width / 7
          horizontalAlignment: Text.AlignHCenter
          text: Qt.locale().dayName(weekday, Locale.ShortFormat)
          weight: Font.Medium
          color: weekday === 0 || weekday === 6 ? Colours.m3tertiary : Colours.m3onSurface
        }
      }
    }

    Item {
      id: days
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumHeight: Tk.px(180)
      Grid {
        id: grid
        columns: 7
        readonly property int lead: (new Date(root.month.getFullYear(), root.month.getMonth(), 1).getDay() - names.first + 7) % 7
        Repeater {
          model: 42
          Item {
            id: cell
            required property int index
            readonly property date date: new Date(root.month.getFullYear(), root.month.getMonth(), index - grid.lead + 1, 12)
            readonly property string day: M.day(date)
            readonly property bool chosen: root.value === day
            readonly property bool today: M.day(NotesStore.now) === day
            readonly property bool weekend: date.getDay() === 0 || date.getDay() === 6
            width: days.width / 7
            height: days.height / 6
            MShape {
              visible: cell.chosen || cell.today
              anchors.centerIn: parent
              implicitSize: Math.min(cell.width, cell.height) - 2
              shape: cell.chosen ? "clover4" : "sunny"
              color: cell.chosen ? Colours.m3tertiary : Colours.m3primary
              NumberAnimation on rotation { running: cell.chosen && root.visible; from: 0; to: 360; duration: 10000; loops: Animation.Infinite }
            }
            MText {
              anchors.centerIn: parent
              text: cell.date.getDate()
              color: cell.chosen ? Colours.m3onTertiary : cell.today ? Colours.m3onPrimary : cell.weekend ? Colours.m3tertiary : Colours.m3onSurfaceVariant
              opacity: cell.chosen || cell.today || cell.date.getMonth() === root.month.getMonth() ? 1 : 0.4
              weight: cell.chosen || cell.today ? Font.Bold : Font.Normal
            }
            StateLayer { radius: Math.min(width, height) / 2; onClicked: root.picked(cell.chosen ? "" : cell.day) }
          }
        }
      }
    }
  }
}
