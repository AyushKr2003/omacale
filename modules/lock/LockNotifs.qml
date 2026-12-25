import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Window
import "../.."

// The notification dock on the lock (the fork's lock/NotifDock.qml): the count
// over a list of the same grouped cards the sidebar shows. Settings › Panels
// › Lock screen can hide the contents ("Unlock for notifications") for a lock
// screen that gives nothing away while it is showing. Clicking the empty-state
// dino picture starts LockDinoGame when the surface takes input.
ColumnLayout {
  id: root

  property var lock: null

  readonly property bool hidden: Config.o.lock.hideNotifs
  readonly property var groups: NotifService.groups
  readonly property bool gameActive: !!root.lock && root.lock.dinoActive === true
  readonly property bool canPlay: !!root.lock && root.lock.onScreen && root.lock.inputEnabled && !root.lock.authenticating

  spacing: Tk.spacing.medium

  MText {
    Layout.fillWidth: true
    text: !root.hidden && root.groups.length > 0 ? (NotifService.count === 1 ? "1 notification" : `${NotifService.count} notifications`) : "Notifications"
    color: Colours.m3outline
    font.family: Tk.mono
    font.pointSize: Tk.body.small
    weight: Font.Medium
    elide: Text.ElideRight
  }

  Item {
    id: clipRect

    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true

    // The fork's empty state: dino picture coloured outlineVariant, clickable
    // to start the game while the lock accepts input.
    Loader {
      z: 1
      anchors.centerIn: parent
      active: opacity > 0
      enabled: !root.gameActive
      opacity: (root.hidden || root.groups.length === 0) && !root.gameActive ? 1 : 0

      Behavior on opacity {
        Anim {
          type: "standardExtraLarge"
        }
      }

      sourceComponent: ColumnLayout {
        spacing: Tk.spacing.largeIncreased

        Item {
          Layout.alignment: Qt.AlignHCenter
          implicitWidth: dino.implicitWidth
          implicitHeight: dino.implicitHeight

          Image {
            id: dino
            anchors.fill: parent
            source: Qt.resolvedUrl("../../assets/dino.png")
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize.width: Math.max(1, Math.round(clipRect.width * 0.8 * Screen.devicePixelRatio))

            layer.enabled: true
            layer.effect: MultiEffect {
              colorization: 1
              brightness: 1
              colorizationColor: Colours.m3outlineVariant
            }
          }

          MouseArea {
            anchors.fill: parent
            enabled: root.canPlay
            cursorShape: root.canPlay ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (root.lock) root.lock.setDinoActive(true)
          }
        }

        MText {
          Layout.alignment: Qt.AlignHCenter
          text: root.hidden ? "Unlock for notifications" : "No notifications"
          color: Colours.m3outlineVariant
          font.family: Tk.mono
          font.pointSize: Tk.body.large
          weight: Font.Medium
        }
      }
    }

    MListView {
      id: list

      anchors.fill: parent
      visible: !root.hidden && !root.gameActive
      spacing: Tk.spacing.small
      clip: true

      model: root.groups

      delegate: NotifGroup {
        required property var modelData

        width: list.width
        groupData: modelData
        // Nothing on a locked screen acts on a notification.
        readOnly: true
        // Caelestia lock/NotifGroup.qml: the cards stand off the dock on the
        // layered high container (secondaryContainer when critical).
        color: critical ? Colours.m3secondaryContainer : Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)
      }

      add: Transition {
        Anim {
          property: "opacity"
          from: 0
          to: 1
          type: "effects"
        }
        Anim {
          property: "scale"
          from: 0
          to: 1
        }
      }

      remove: Transition {
        Anim {
          property: "opacity"
          to: 0
          type: "effects"
        }
        Anim {
          property: "scale"
          to: 0.6
        }
      }

      displaced: Transition {
        Anim {
          properties: "opacity,scale"
          to: 1
          type: "effects"
        }
        Anim {
          property: "y"
        }
      }
    }

    Loader {
      z: 2
      anchors.fill: parent
      active: root.gameActive
      visible: active

      sourceComponent: LockDinoGame {
        lock: root.lock
        onExit: if (root.lock) root.lock.setDinoActive(false)
      }
    }
  }
}
