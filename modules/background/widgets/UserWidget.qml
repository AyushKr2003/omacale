import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."

// The fork's widgets/UserCardWidget.qml, with what Omacale already has:
// ~/.face as Dashboard.qml draws it, Sys.user, Sys.uptime, Sys.osName and Sys.wm.
// Hostname, email/IP, the fork's distro badges and action buttons are omitted.
Item {
  id: root
  property var card
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property int hour: clock.date.getHours()
  readonly property string greeting: hour < 5 || hour >= 21 ? "Good night" : hour < 12 ? "Good morning" : hour < 17 ? "Good afternoon" : "Good evening"
  readonly property string shortUp: Sys.uptime ? "up " + Sys.uptime.replace(/ (day|hour|minute)s?,?/g, (m, unit) => unit[0]) : "--"
  readonly property string up: Sys.uptime ? "up " + Sys.uptime : "--"

  component Line: MText { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small) }
  component Avatar: Item {
    id: av
    property real side: 74
    implicitWidth: root.card.px(side)
    implicitHeight: implicitWidth
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitWidth
    readonly property color fallback: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)
    MShape {
      id: maskShape
      anchors.centerIn: parent
      implicitSize: av.implicitWidth
      shape: "pill"
      color: Qt.alpha(av.fallback, 1)
      opacity: av.fallback.a
    }
    Item {
      anchors.fill: parent
      layer.enabled: true
      layer.effect: ShaderMaskEffect { maskItem: maskShape }
      Image {
        id: face
        anchors.fill: parent
        source: "file://" + Quickshell.env("HOME") + "/.face"
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Tk.px(256)
        sourceSize.height: Tk.px(256)
        cache: false
      }
      MIcon {
        anchors.centerIn: parent
        visible: face.status !== Image.Ready
        text: "person"
        size: root.card.pt(Tk.iconSize.extraLarge * av.side / 74)
        fill: 1
        color: Colours.m3onSurfaceVariant
      }
    }
  }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "1x1" ? tile : root.card.size === "2x2" ? big : wide
  }

  Component {
    id: tile
    Item {
      ColumnLayout {
        anchors.centerIn: parent
        width: parent.width
        spacing: root.card.px(3)
        Avatar { Layout.alignment: Qt.AlignHCenter; side: root.card.shaped ? 52 : 62 }
        Line {
          horizontalAlignment: Text.AlignHCenter
          text: Sys.user
          font.pointSize: root.card.pt(Tk.label.large)
          weight: Font.Bold
        }
        Line {
          visible: root.card.shape !== "pill"
          horizontalAlignment: Text.AlignHCenter
          text: root.shortUp
          color: Colours.m3primary
        }
      }
    }
  }

  Component {
    id: wide
    RowLayout {
      spacing: root.card.px(14)
      Avatar { side: 78 }
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        spacing: root.card.px(3)
        Line { text: root.greeting; weight: Font.DemiBold; color: Colours.m3primary }
        Line {
          text: Sys.user
          font.pointSize: root.card.pt(Tk.headline.small)
          weight: Font.Bold
        }
        Line { text: Sys.wm + " · " + root.up; color: Colours.m3onSurfaceVariant }
      }
    }
  }

  Component {
    id: big
    ColumnLayout {
      spacing: root.card.px(10)
      RowLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.px(12)
        Avatar { side: 82 }
        ColumnLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.card.px(2)
          Line { text: root.greeting; font.pointSize: root.card.pt(Tk.label.medium); weight: Font.DemiBold; color: Colours.m3primary }
          Line { text: Sys.user; font.pointSize: root.card.pt(Tk.headline.medium); weight: Font.Bold }
          Line { text: Sys.osName; color: Colours.m3onSurfaceVariant }
        }
      }
      Item { Layout.fillHeight: true }
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.px(4)
        Row {
          leftPadding: root.card.px(22)
          spacing: root.card.px(6)
          Rectangle { width: root.card.px(8); height: width; radius: width / 2; color: root.card.tone(Colours.m3secondaryContainer) }
          Rectangle { width: root.card.px(12); height: width; radius: width / 2; color: root.card.tone(Colours.m3secondaryContainer) }
        }
        Rectangle {
          Layout.fillWidth: true
          implicitHeight: root.card.px(54)
          radius: Tk.rounding.extraLarge
          color: root.card.tone(Colours.m3secondaryContainer)
          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.card.px(14)
            anchors.rightMargin: root.card.px(14)
            spacing: root.card.px(8)
            MIcon { text: "select_window"; size: root.card.pt(Tk.iconSize.medium); color: Colours.m3onSecondaryContainer }
            ColumnLayout {
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              spacing: 1
              Line { text: Sys.wm; font.pointSize: root.card.pt(Tk.label.medium); weight: Font.DemiBold; color: Colours.m3onSecondaryContainer }
              Line { text: root.up; color: Qt.alpha(Colours.m3onSecondaryContainer, 0.85) }
            }
          }
        }
      }
    }
  }
}
