import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../core/FocusMath.js" as M
import "../../../core/WidgetGrid.js" as G

// The fork's widgets/CountdownWidget.qml, on FocusLedger: the countdowns added
// in the dashboard's Focus tab, or a date of the widget's own.
Item {
  id: root
  property var card
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property string dayKey: Qt.formatDate(clock.date, "yyyy-MM-dd")
  readonly property var today: M.fromKey(dayKey)
  readonly property var opts: card && card.entry && card.entry.options ? card.entry.options : ({})
  readonly property var items: G.validDate(opts.customDate) ? [{ title: opts.customTitle || "Countdown", date: opts.customDate }] : M.byDate(FocusLedger.countdowns, today)
  readonly property bool has: items.length > 0
  property int offset: 0
  readonly property var current: has ? items[offset % items.length] : null
  readonly property int days: current ? M.daysUntil(current.date, today) : 0
  function shortDate(d) { return Qt.formatDate(M.fromKey(d), "MMM d, yyyy") }
  function plural(n, word) { return n + " " + word + (n === 1 ? "" : "s") }
  function daysText(d) { return d === 0 ? "Today" : Math.abs(d) + "d" }
  // Under the number of days: the weeks in it, or which way it counts.
  function subText(d) {
    const w = Math.floor(d / 7), r = d % 7
    return d === 0 ? "" : d < 0 ? "ago" : w === 0 ? "left" : w + "w" + (r ? " " + r + "d" : "")
  }
  function longText(d) {
    const w = Math.floor(d / 7), r = d % 7
    return d === 0 ? "Happening today" : d < 0 ? plural(-d, "day") + " ago"
      : (w ? plural(w, "week") + (r ? ", " : "") : "") + (r ? plural(r, "day") : "") + " left"
  }
  function next() { if (items.length > 1) offset = (offset + 1) % items.length }

  component Line: MText { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small) }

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
        Line {
          horizontalAlignment: Text.AlignHCenter
          text: root.has ? root.current.title : "No countdowns"
          weight: Font.DemiBold
          color: root.has ? Colours.m3primary : Colours.m3onSurface
        }
        Line {
          visible: root.has
          horizontalAlignment: Text.AlignHCenter
          text: root.daysText(root.days)
          font.family: Tk.clock
          font.pointSize: root.card.pt(Tk.font(root.card.shaped ? 23 : 28))
          axes: ({ "tnum": 1 })
          weight: Font.Bold
        }
        Rectangle {
          visible: root.has && sub.text !== ""
          Layout.alignment: Qt.AlignHCenter
          Layout.maximumWidth: parent.width
          implicitWidth: Math.min(parent.width, sub.implicitWidth + root.card.px(12))
          implicitHeight: root.card.px(18)
          radius: height / 2
          color: root.card.innerStrong
          MText {
            id: sub
            anchors.centerIn: parent
            width: Math.min(implicitWidth, Math.max(0, parent.width - root.card.px(8)))
            horizontalAlignment: Text.AlignHCenter
            text: !root.current ? "" : root.card.shaped ? root.subText(root.days) : root.shortDate(root.current.date)
            font.pointSize: root.card.pt(Tk.label.small)
            color: Colours.m3onSurfaceVariant
            elide: Text.ElideRight
          }
        }
        MText {
          visible: !root.has
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          horizontalAlignment: Text.AlignHCenter
          text: "Add one in the Focus tab"
          font.pointSize: root.card.pt(Tk.label.small)
          color: Colours.m3onSurfaceVariant
          wrapMode: Text.WordWrap
          maximumLineCount: 2
          elide: Text.ElideRight
        }
      }
      StateLayer {
        enabled: root.card.locked && root.items.length > 1
        radius: root.card.shaped ? width / 2 : Tk.rounding.extraLarge
        onClicked: root.next()
      }
    }
  }
  Component {
    id: wide
    RowLayout {
      spacing: root.card.px(12)
      Item {
        Layout.preferredWidth: root.card.px(92)
        Layout.preferredHeight: root.card.px(92)
        Layout.alignment: Qt.AlignVCenter
        MShape {
          anchors.fill: parent
          implicitSize: parent.width
          shape: "cookie9"
          color: root.card.tone(root.has ? Colours.m3primaryContainer : Colours.m3secondaryContainer)
        }
        ColumnLayout {
          anchors.centerIn: parent
          width: Math.max(0, parent.width - root.card.px(16))
          spacing: 0
          MIcon { visible: !root.has; Layout.alignment: Qt.AlignHCenter; text: "event_upcoming"; size: root.card.pt(Tk.iconSize.large); color: Colours.m3onSecondaryContainer }
          Line {
            visible: root.has
            horizontalAlignment: Text.AlignHCenter
            text: root.daysText(root.days)
            font.family: Tk.clock
            font.pointSize: root.card.pt(Tk.font(21))
            axes: ({ "tnum": 1 })
            weight: Font.Bold
            color: Colours.m3onPrimaryContainer
          }
          Line { visible: root.has && text !== ""; horizontalAlignment: Text.AlignHCenter; text: root.subText(root.days); color: Colours.m3onPrimaryContainer }
        }
        StateLayer { enabled: root.card.locked && root.items.length > 1; radius: width / 2; onClicked: root.next() }
      }
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.px(3)
        Line { text: root.has ? root.current.title : "No countdowns"; font.pointSize: root.card.pt(Tk.title.small); weight: Font.DemiBold }
        Line { visible: root.has; text: root.has ? root.shortDate(root.current.date) : ""; font.pointSize: root.card.pt(Tk.label.medium); color: Colours.m3primary }
        MText {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: !root.has ? "Add them in the dashboard's Focus tab"
            : root.longText(root.days)
          font.pointSize: root.card.pt(Tk.label.small)
          color: Colours.m3onSurfaceVariant
          wrapMode: Text.WordWrap
          maximumLineCount: 2
          elide: Text.ElideRight
        }
      }
    }
  }
  Component {
    id: big
    ColumnLayout {
      spacing: root.card.px(8)
      RowLayout {
        Layout.fillWidth: true
        spacing: root.card.px(6)
        MIcon { text: "event_upcoming"; size: root.card.pt(Tk.iconSize.medium); color: Colours.m3primary }
        Line { text: "Countdowns"; font.pointSize: root.card.pt(Tk.title.small); weight: Font.DemiBold }
        Rectangle {
          visible: root.has
          implicitWidth: countLabel.implicitWidth + root.card.px(12)
          implicitHeight: root.card.px(20)
          radius: height / 2
          color: root.card.innerStrong
          MText { id: countLabel; anchors.centerIn: parent; text: root.items.length; font.pointSize: root.card.pt(Tk.label.small); color: Colours.m3onSurfaceVariant }
        }
      }
      Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        ColumnLayout {
          visible: !root.has
          anchors.centerIn: parent
          width: Math.max(0, parent.width - root.card.px(16))
          spacing: root.card.px(4)
          MText { Layout.fillWidth: true; Layout.minimumWidth: 0; horizontalAlignment: Text.AlignHCenter; text: "No countdowns"; font.pointSize: root.card.pt(Tk.title.small); weight: Font.DemiBold; elide: Text.ElideRight }
          MText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            horizontalAlignment: Text.AlignHCenter
            text: "Add them in the dashboard's Focus tab"
            font.pointSize: root.card.pt(Tk.body.small)
            color: Colours.m3onSurfaceVariant
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
          }
        }
        FadeFlickable {
          id: listView
          visible: root.has
          anchors.fill: parent
          fadeAmount: 0.08
          clip: true
          contentHeight: listCol.implicitHeight
          Column {
            id: listCol
            width: listView.width
            spacing: root.card.px(6)
            Repeater {
              model: root.items
              Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property int d: M.daysUntil(modelData.date, root.today)
                readonly property bool first: index === 0
                width: listCol.width
                height: root.card.px(52)
                radius: Tk.rounding.large
                color: root.card.inner
                border.width: 1
                border.color: root.card.innerRim
                RowLayout {
                  anchors.fill: parent
                  anchors.leftMargin: root.card.px(8)
                  anchors.rightMargin: root.card.px(12)
                  spacing: root.card.px(8)
                  MShape {
                    implicitSize: root.card.px(34)
                    shape: row.first ? "sunny" : "cookie6"
                    color: root.card.tone(row.first ? Colours.m3primaryContainer : Colours.m3tertiaryContainer)
                    MIcon {
                      anchors.centerIn: parent
                      text: row.first ? "school" : "flag"
                      size: root.card.pt(Tk.iconSize.small)
                      color: row.first ? Colours.m3onPrimaryContainer : Colours.m3onTertiaryContainer
                    }
                  }
                  ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 0
                    Line { text: row.modelData.title; font.pointSize: root.card.pt(Tk.body.small); weight: Font.DemiBold }
                    Line { text: root.shortDate(row.modelData.date); color: Colours.m3onSurfaceVariant }
                  }
                  ColumnLayout {
                    spacing: 0
                    MText { Layout.alignment: Qt.AlignRight; text: root.daysText(row.d); font.pointSize: root.card.pt(Tk.title.small); weight: Font.Bold; color: row.first ? Colours.m3primary : Colours.m3tertiary }
                    MText { Layout.alignment: Qt.AlignRight; visible: text !== ""; text: root.subText(row.d); font.pointSize: root.card.pt(Tk.label.small); color: Colours.m3onSurfaceVariant }
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
