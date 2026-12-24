import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../core/WidgetGrid.js" as G

// The fork's widgets/CalendarWidget.qml.
Item {
  id: root
  property var card
  readonly property string dayKey: Qt.formatDate(clock.date, "yyyy-MM-dd")
  readonly property date today: new Date(dayKey + "T12:00:00")
  onDayKeyChanged: NotesStore.refresh()
  readonly property bool shown: !!card && !!card.host && card.host.shown && visible
  onShownChanged: if (shown) NotesStore.refresh()
  readonly property int openTodos: NotesStore.active.length
  property int offset: 0
  readonly property date view: new Date(today.getFullYear(), today.getMonth() + offset, 1)
  SystemClock { id: clock; precision: SystemClock.Minutes }

  component Line: MText { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small) }
  component Dated: ColumnLayout {
    property int align: Text.AlignLeft
    property string format: "ddd"
    spacing: root.card.px(1)
    Line { horizontalAlignment: parent.align; text: Qt.formatDate(root.today, parent.format).toUpperCase(); font.letterSpacing: 1.2; weight: Font.Bold; color: Colours.m3primary }
    Line { horizontalAlignment: parent.align; text: root.today.getDate(); font.family: Tk.clock; font.pointSize: root.card.pt(Tk.font(38)); axes: ({}); weight: Font.Bold }
    Line { horizontalAlignment: parent.align; text: Qt.formatDate(root.today, "MMM yyyy"); color: Colours.m3onSurfaceVariant }
  }
  component Day: Item {
    property var d
    property real side: 24
    Layout.fillWidth: true
    implicitHeight: root.card.px(side)
    MShape { visible: parent.d.today; anchors.centerIn: parent; implicitSize: Math.min(root.card.px(28), parent.height); shape: "sunny"; color: Colours.m3primary }
    MText {
      anchors.centerIn: parent
      text: parent.d.day
      font.pointSize: root.card.pt(Tk.label.small)
      weight: parent.d.today ? Font.Bold : Font.Medium
      color: parent.d.today ? Colours.m3onPrimary : !parent.d.inMonth ? Qt.alpha(Colours.m3onSurfaceVariant, 0.4) : parent.d.weekend ? Colours.m3tertiary : Colours.m3onSurface
    }
  }
  component Name: MText {
    property int n
    Layout.fillWidth: true
    horizontalAlignment: Text.AlignHCenter
    text: Qt.locale().dayName((n + 1) % 7, Locale.NarrowFormat)
    font.pointSize: root.card.pt(Tk.label.small)
    weight: Font.DemiBold
    color: n > 4 ? Colours.m3tertiary : Colours.m3onSurfaceVariant
  }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "1x2" ? wide : root.card.size === "2x2" ? big : tile
  }
  Component { id: tile; Item { Dated { anchors.centerIn: parent; width: parent.width; align: Text.AlignHCenter } } }
  Component {
    id: wide
    RowLayout {
      spacing: root.card.px(10)
      Dated { format: "dddd"; Layout.fillWidth: false; Layout.preferredWidth: root.card.px(92) }
      Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; Layout.margins: root.card.px(8); color: Qt.alpha(Colours.m3outlineVariant, 0.6) }
      ColumnLayout {
        spacing: root.card.px(6)
        RowLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.card.px(6)
          Line { text: "This week"; weight: Font.DemiBold; color: Colours.m3onSurfaceVariant }
          Rectangle {
            visible: root.openTodos > 0
            implicitWidth: todoCount.implicitWidth + root.card.px(12)
            implicitHeight: root.card.px(20)
            radius: height / 2
            color: root.card.tone(Colours.m3secondaryContainer)
            MText {
              id: todoCount
              anchors.centerIn: parent
              text: root.openTodos + " open"
              font.pointSize: root.card.pt(Tk.label.small)
              weight: Font.DemiBold
              color: Colours.m3onSecondaryContainer
            }
          }
        }
        RowLayout {
          spacing: 0
          Repeater {
            model: 7
            ColumnLayout {
              id: col
              required property int index
              readonly property date at: new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate() - (root.today.getDay() + 6) % 7 + index)
              Layout.fillWidth: true
              Name { n: col.index }
              Day { d: ({ day: col.at.getDate(), inMonth: true, weekend: col.index > 4, today: col.at.toDateString() === root.today.toDateString() }) }
            }
          }
        }
      }
    }
  }
  Component {
    id: big
    ColumnLayout {
      spacing: root.card.px(4)
      RowLayout {
        Layout.fillWidth: true
        IconButton { type: "tonal"; icon: "chevron_left"; iconSize: root.card.pt(Tk.iconSize.small); padding: root.card.px(5); onClicked: root.offset-- }
        Item {
          Layout.fillWidth: true
          Layout.fillHeight: true
          StateLayer { radius: height / 2; disabled: root.offset === 0; onClicked: root.offset = 0 }
          MText { anchors.centerIn: parent; text: Qt.formatDate(root.view, "MMMM yyyy"); font.pointSize: root.card.pt(Tk.title.small); weight: Font.DemiBold; color: root.offset ? Colours.m3primary : Colours.m3onSurface }
        }
        IconButton { type: "tonal"; icon: "chevron_right"; iconSize: root.card.pt(Tk.iconSize.small); padding: root.card.px(5); onClicked: root.offset++ }
      }
      RowLayout { Layout.fillWidth: true; Layout.topMargin: root.card.px(4); spacing: 0; Repeater { model: 7; Name { required property int index; n: index } } }
      GridLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        columns: 7
        rowSpacing: 0
        columnSpacing: 0
        Repeater { model: G.month(root.view.getFullYear(), root.view.getMonth(), root.today); Day { required property var modelData; d: modelData; Layout.fillHeight: true } }
      }
    }
  }
}
