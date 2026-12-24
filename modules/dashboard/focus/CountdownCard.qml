import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/FocusMath.js" as M

// Days left to exams and the like (the fork's FocusTab.qml, 2C). Added and
// removed here; the fork does it in its settings.
GlassCard {
  id: root
  signal addRequested()
  readonly property var today: M.fromKey(FocusLedger.todayKey)
  readonly property var items: M.byDate(FocusLedger.countdowns, today)
  property string sure: ""
  radius: Tk.rounding.extraLarge
  Timer { id: sureTimer; interval: 3000; onTriggered: root.sure = "" }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: Tk.padding.medium
    spacing: Tk.px(6)
    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      MIcon { text: "event_upcoming"; fill: 1; size: Tk.iconSize.medium; color: Colours.m3secondary }
      MText { Layout.fillWidth: true; text: "Countdowns"; font.pointSize: Tk.title.small }
      IconButton { type: "tonal"; icon: "add"; iconSize: Tk.iconSize.small; padding: Tk.padding.extraSmall; disabled: !FocusLedger.ready; onClicked: root.addRequested() }
    }
    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true
      MText { anchors.centerIn: parent; visible: root.items.length === 0; text: "Press + to count down to a date"; color: Colours.m3onSurfaceVariant }
      FadeFlickable {
        id: view
        anchors.fill: parent
        fadeAmount: 0.08
        clip: true
        contentHeight: list.implicitHeight
        Column {
          id: list
          width: view.width
          spacing: Tk.px(6)
          Repeater {
            model: root.items
            Rectangle {
              id: item
              required property var modelData
              required property int index
              readonly property int days: M.daysUntil(modelData.date, root.today)
              readonly property bool first: index === 0
              width: list.width
              height: Tk.px(50)
              radius: Tk.rounding.large
              color: Colours.m3surfaceContainerHigh
              HoverHandler { id: hover }
              RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Tk.padding.small
                anchors.rightMargin: Tk.padding.medium
                spacing: Tk.spacing.small
                MShape {
                  implicitSize: Tk.px(32)
                  shape: item.first ? "sunny" : "cookie6"
                  color: item.first ? Colours.m3primaryContainer : Colours.m3tertiaryContainer
                  MIcon { anchors.centerIn: parent; text: item.first ? "school" : "flag"; color: item.first ? Colours.m3onPrimaryContainer : Colours.m3onTertiaryContainer }
                }
                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: 0
                  MText { Layout.fillWidth: true; text: item.modelData.title; font.pointSize: Tk.label.medium; weight: Font.DemiBold; elide: Text.ElideRight; maximumLineCount: 1 }
                  MText { Layout.fillWidth: true; text: Qt.formatDate(M.fromKey(item.modelData.date), "MMM d, yyyy"); font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant; elide: Text.ElideRight }
                }
                IconButton {
                  type: "text"
                  iconSize: Tk.iconSize.small
                  opacity: hover.hovered || stateLayer.focused || root.sure === item.modelData.id ? 1 : 0.01
                  icon: root.sure === item.modelData.id ? "check" : "delete"
                  inactiveOnColour: root.sure === item.modelData.id ? Colours.m3error : Colours.m3onSurfaceVariant
                  onClicked: {
                    if (root.sure === item.modelData.id) { root.sure = ""; FocusLedger.removeCountdown(item.modelData.id) }
                    else { root.sure = item.modelData.id; sureTimer.restart() }
                  }
                  Behavior on opacity { Anim { type: "fastEffects" } }
                }
                ColumnLayout {
                  spacing: 0
                  MText { Layout.alignment: Qt.AlignRight; text: item.days === 0 ? "Today" : item.days + "d"; font.pointSize: Tk.title.small; weight: Font.Bold; color: item.first ? Colours.m3primary : Colours.m3tertiary }
                  MText { Layout.alignment: Qt.AlignRight; visible: item.days >= 7; text: Math.floor(item.days / 7) + "w " + item.days % 7 + "d"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
                }
              }
            }
          }
        }
      }
    }
  }
}
