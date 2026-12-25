import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../session/SessionItems.js" as Session

// The fork's widgets/UserCardWidget.qml, with what Omacale already has:
// ~/.face in the dashboard's picture shape, Sys.user, Sys.hostname, Sys.uptime,
// Sys.osName and Sys.wm. Its buttons lock the screen, open Settings and open the
// session menu.
Item {
  id: root
  property var card
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property int hour: clock.date.getHours()
  readonly property string greeting: hour < 5 ? "Good night" : hour < 12 ? "Good morning" : hour < 17 ? "Good afternoon" : "Good evening"
  readonly property string shortUp: Sys.uptime ? Sys.uptime.replace(/ (day|hour|minute)s?,?/g, (m, unit) => unit[0]) : "--"
  readonly property string host: Sys.hostname || "linux"
  readonly property bool actions: !card || !card.entry.options || card.entry.options.showActions !== false

  function lock() { Quickshell.execDetached(["bash", "-lc", Session.command("lock", Config.o.session)]) }
  function settings() { if (card && card.host) card.host.drawerRequested("settings", "") }
  function session() { if (card && card.host) card.host.drawerRequested("session", "") }

  component Line: MText { property real f: 1; Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small, f) }

  // The picture in its shape on a tinted one, with the bar's logo and a badge.
  component Avatar: Item {
    id: av
    property real side: 74
    property real len: root.card.px(side)
    readonly property string shape: Config.o.dashboard.profileShape || "pill"
    implicitWidth: Math.max(16, len)
    implicitHeight: implicitWidth
    MShape {
      anchors.fill: parent
      shape: av.shape
      color: root.card.tone(Colours.m3primaryContainer)
    }
    MShape {
      id: maskShape
      anchors.centerIn: parent
      width: Math.max(8, av.width - 4)
      height: width
      visible: false
      shape: av.shape
      color: "white"
    }
    Item {
      anchors.fill: maskShape
      visible: face.status === Image.Ready
      layer.enabled: visible
      layer.effect: ShaderMaskEffect { maskItem: maskShape }
      Image {
        id: face
        anchors.fill: parent
        source: Face.source
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Tk.px(256)
        sourceSize.height: Tk.px(256)
        cache: false
      }
    }
    MIcon {
      anchors.centerIn: parent
      visible: face.status !== Image.Ready
      text: "person"
      size: Tk.scaled(Tk.iconSize.extraLarge, Math.max(0.45, av.width / Tk.px(72)))
      color: Colours.m3onPrimaryContainer
    }
    MShape {
      width: Math.max(10, Math.round(av.width * 0.36))
      height: width
      x: -Math.round(width * 0.14)
      y: x
      shape: "gem"
      color: root.card.tone(Colours.m3primaryContainer)
      LogoIcon {
        anchors.centerIn: parent
        value: Config.o.bar.logoIcon
        size: Math.max(6, Math.round(av.width * (value === "crescent" ? 0.22 : 0.21)))
        colour: Colours.m3onPrimaryContainer
        bottomColour: Colours.m3onPrimaryContainer
      }
    }
    MShape {
      width: Math.max(10, Math.round(av.width * 0.32))
      height: width
      x: parent.width - width + Math.round(width * 0.12)
      y: x
      shape: "clamShell"
      color: root.card.tone(Colours.m3tertiaryContainer)
      MIcon {
        anchors.centerIn: parent
        text: "verified_user"
        size: Tk.scaled(Tk.iconSize.small, Math.max(0.55, av.width / Tk.px(88)))
        color: Colours.m3onTertiaryContainer
      }
    }
  }

  component Btn: IconButton {
    type: "tonal"
    fillWidth: true
    shapeMorph: true
    iconSize: root.card.pt(Tk.iconSize.medium, 0.94)
    padding: Math.max(4, root.card.gap(Tk.padding.small * 0.94))
    inactiveColour: root.card.material ? Colours.m3secondaryContainer : Qt.alpha(Colours.m3secondaryContainer, Colours.light ? 0.62 : 0.44)
  }
  component WordBtn: IconTextButton {
    type: "tonal"
    isRound: true
    fillWidth: true
    shapeMorph: true
    fontSize: root.card.pt(Tk.body.small)
    horizontalPadding: Math.max(6, root.card.px(10))
    verticalPadding: Math.max(3, root.card.px(6))
    tonalColour: root.card.material ? Colours.m3secondaryContainer : Qt.alpha(Colours.m3secondaryContainer, Colours.light ? 0.62 : 0.44)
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
        spacing: root.card.gap(3)
        Avatar { Layout.alignment: Qt.AlignHCenter; len: Math.max(Tk.px(30), Math.min(root.card.px(root.card.shaped ? 48 : 54), root.card.room - root.card.px(34))) }
        Line {
          horizontalAlignment: Text.AlignHCenter
          text: Sys.user
          font.pointSize: root.card.pt(Tk.title.small, 0.92)
          weight: Font.Bold
        }
        Line {
          id: upLine
          f: 0.84
          horizontalAlignment: Text.AlignHCenter
          // In words where they fit.
          text: long.width <= width ? long.text : root.shortUp
          color: Colours.m3primary
          TextMetrics { id: long; font: upLine.font; text: Sys.uptime || "--" }
        }
      }
      StateLayer { radius: root.card.shaped ? width / 2 : root.card.corner; onClicked: root.settings() }
    }
  }

  Component {
    id: wide
    RowLayout {
      spacing: Math.max(6, root.card.gap(Tk.spacing.large))
      Avatar { side: 78; Layout.alignment: Qt.AlignVCenter }
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        spacing: root.card.gap(3)
        Line { f: 0.92; text: root.greeting; weight: Font.DemiBold; color: Colours.m3primary }
        Line {
          text: Sys.user
          font.pointSize: root.card.pt(Tk.headline.small, 0.92)
          weight: Font.Bold
        }
        Line { f: 0.9; text: root.host + " · " + root.shortUp; color: Colours.m3onSurfaceVariant }
        ButtonRow {
          visible: root.actions
          Layout.fillWidth: true
          Layout.topMargin: root.card.px(3)
          spacing: root.card.gap(Tk.spacing.extraSmall)
          Btn { icon: "lock"; onClicked: root.lock() }
          Btn { icon: "tune"; onClicked: root.settings() }
          Btn { icon: "power_settings_new"; onClicked: root.session() }
        }
      }
    }
  }

  Component {
    id: big
    ColumnLayout {
      spacing: Math.max(4, root.card.gap(Tk.spacing.medium))
      RowLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: Math.max(6, root.card.gap(Tk.spacing.medium))
        Avatar { side: 80; Layout.alignment: Qt.AlignVCenter }
        ColumnLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          Layout.alignment: Qt.AlignVCenter
          spacing: Math.max(1, root.card.px(2))
          Line { text: root.greeting; font.pointSize: root.card.pt(Tk.label.medium, 0.96); weight: Font.DemiBold; color: Colours.m3primary }
          Line { text: Sys.user; font.pointSize: root.card.pt(Tk.headline.medium, 0.94); weight: Font.Bold }
          Line { f: 0.92; text: Sys.osName; color: Colours.m3onSurfaceVariant }
        }
      }
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.gap(4)
        Row {
          leftPadding: root.card.px(24)
          spacing: root.card.px(6)
          Rectangle { width: root.card.px(8); height: width; radius: width / 2; color: root.card.tone(Colours.m3secondaryContainer) }
          Rectangle { width: root.card.px(12); height: width; radius: width / 2; color: root.card.tone(Colours.m3secondaryContainer) }
        }
        Rectangle {
          Layout.fillWidth: true
          implicitHeight: root.card.px(50)
          radius: root.card.rounding(Tk.rounding.extraLarge)
          color: root.card.tone(Colours.m3secondaryContainer)
          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.card.gap(Tk.padding.medium)
            anchors.rightMargin: root.card.gap(Tk.padding.medium)
            spacing: Math.max(4, root.card.gap(Tk.spacing.small))
            MIcon { text: "select_window"; size: root.card.pt(Tk.iconSize.medium, 0.96); color: Colours.m3onSecondaryContainer }
            ColumnLayout {
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              spacing: 0
              Line { text: root.host + " · " + Sys.wm; font.pointSize: root.card.pt(Tk.label.medium, 0.94); weight: Font.DemiBold; color: Colours.m3onSecondaryContainer }
              Line { text: "up " + root.shortUp; font.pointSize: root.card.pt(Tk.body.small, 0.9); color: Qt.alpha(Colours.m3onSecondaryContainer, 0.82) }
            }
          }
        }
      }
      Item { Layout.fillHeight: true }
      ButtonRow {
        visible: root.actions
        Layout.fillWidth: true
        spacing: root.card.gap(Tk.spacing.extraSmall)
        WordBtn { icon: "lock"; text: "Lock"; onClicked: root.lock() }
        Btn { fillWidth: false; icon: "tune"; onClicked: root.settings() }
        WordBtn { icon: "power_settings_new"; text: "Power"; onClicked: root.session() }
      }
    }
  }
}
