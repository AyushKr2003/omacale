pragma ComponentBehavior: Bound

import QtQuick
import "../.."

// Centre hero shape (~/.face when idle -> per-action MShape), action title,
// confirmation/action pill, and keybind hints (ported from ActionDetails.qml).
Item {
  id: root

  property var actions: []
  property int selected: -1
  property bool immediate: false
  property bool dragging: false
  property string armedActionId: ""
  property bool confirmDangerous: true
  property string idleShape: "flower"

  readonly property var currentAction: (selected >= 0 && selected < actions.length) ? actions[selected] : null
  readonly property bool isDanger: currentAction !== null && currentAction.dangerous === true
  readonly property bool isArmed: currentAction !== null && armedActionId === currentAction.id
  readonly property color accent: isDanger ? Colours.m3error : Colours.m3primary
  readonly property color accentForeground: isDanger ? Colours.m3onError : Colours.m3onPrimary
  readonly property string targetShape: currentAction ? currentAction.shape : idleShape
  readonly property bool showAvatar: currentAction === null && Face.there && faceImg.status === Image.Ready

  implicitWidth: 560
  implicitHeight: 278

  Column {
    anchors.horizontalCenter: parent.horizontalCenter
    width: root.width
    spacing: 14

    // Morphing 128x128 hero shape with ~/.face avatar when idle.
    Item {
      anchors.horizontalCenter: parent.horizontalCenter
      width: 128
      height: 128
      scale: root.isArmed ? 1.07 : (root.currentAction ? 1.02 : 1.0)
      transformOrigin: Item.Center

      Behavior on scale {
        enabled: !root.immediate
        Anim { type: "fastSpatial" }
      }

      MShape {
        anchors.fill: parent
        implicitSize: 128
        shape: root.targetShape
        morphDuration: Tk.durations.defaultSpatial
        morphCurve: Tk.curves.defaultSpatial
        rotation: root.currentAction ? (root.selected * 12 - 18) : 0
        color: root.isArmed
          ? root.accent
          : (root.isDanger
            ? Colours.m3errorContainer
            : (root.currentAction ? Colours.m3primaryContainer : Colours.m3surfaceContainerHigh))

        Behavior on rotation {
          enabled: !root.immediate
          Anim { type: "spatial" }
        }
        Behavior on color {
          enabled: !root.immediate
          CAnim {}
        }
      }

      MShape {
        id: avatarMask
        anchors.fill: parent
        implicitSize: 128
        visible: false
        shape: root.targetShape
        color: "#ffffff"
        morphDuration: Tk.durations.defaultSpatial
        morphCurve: Tk.curves.defaultSpatial
      }

      Item {
        anchors.fill: parent
        opacity: root.showAvatar ? 1 : 0
        visible: opacity > 0.01
        layer.enabled: visible
        layer.smooth: true
        layer.effect: ShaderMaskEffect { maskItem: avatarMask }

        Image {
          id: faceImg
          anchors.fill: parent
          source: Face.there ? Face.source : ""
          sourceSize: Qt.size(256, 256)
          fillMode: Image.PreserveAspectCrop
          smooth: true
          mipmap: true
          asynchronous: true
        }

        Behavior on opacity {
          enabled: !root.immediate
          Anim { type: "fastEffects" }
        }
      }

      TextMetrics {
        id: heroIconMetrics
        font: heroIcon.font
        text: heroIcon.text
      }

      MIcon {
        id: heroIcon
        renderType: Text.CurveRendering
        x: (parent.width - heroIconMetrics.tightBoundingRect.width) / 2 - heroIconMetrics.tightBoundingRect.x
        y: (parent.height - heroIconMetrics.tightBoundingRect.height) / 2 - heroIconMetrics.tightBoundingRect.y - baselineOffset
        text: root.currentAction ? root.currentAction.icon : "power_settings_new"
        fill: root.currentAction ? 1 : 0
        font.pointSize: 36
        axes: ({ "FILL": root.currentAction ? 1 : 0, "GRAD": Colours.light ? 0 : -25, "opsz": 48 })
        color: root.isArmed
          ? root.accentForeground
          : (root.isDanger
            ? Colours.m3onErrorContainer
            : (root.currentAction ? Colours.m3onPrimaryContainer : Colours.m3onSurfaceVariant))
        opacity: (root.currentAction !== null || !root.showAvatar) ? 1 : 0
        scale: root.currentAction !== null ? 1.0 : 0.72
        transformOrigin: Item.Center

        Behavior on opacity {
          enabled: !root.immediate
          Anim { type: "fastEffects" }
        }
        Behavior on scale {
          enabled: !root.immediate
          Anim { type: "fastSpatial" }
        }
        Behavior on color {
          enabled: !root.immediate
          CAnim {}
        }
      }
    }

    MText {
      renderType: Text.CurveRendering
      width: parent.width
      height: 48
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: root.currentAction ? root.currentAction.title : "Session"
      color: root.isDanger ? Colours.m3error : Colours.m3onSurface
      font.pointSize: 28.5
      weight: 800
      axes: ({ "ROND": 100, "opsz": 38 })

      Behavior on color {
        enabled: !root.immediate
        CAnim {}
      }
    }

    Rectangle {
      id: actionPill
      anchors.horizontalCenter: parent.horizontalCenter
      height: 36
      width: Math.max(150, actionPillLabel.implicitWidth + 36)
      radius: 18
      color: root.isArmed
        ? root.accent
        : (root.isDanger
          ? Colours.m3errorContainer
          : (root.currentAction ? Colours.m3primaryContainer : Colours.m3surfaceContainerHigh))
      transformOrigin: Item.Center

      Behavior on width {
        enabled: !root.immediate
        Anim { type: "fastSpatial" }
      }
      Behavior on color {
        enabled: !root.immediate
        CAnim {}
      }

      SequentialAnimation on scale {
        running: root.isArmed && root.visible
        loops: Animation.Infinite
        onStopped: actionPill.scale = 1.0

        NumberAnimation { to: 1.05; duration: Math.round(420 * Tk.animScale); easing.type: Easing.InOutSine }
        NumberAnimation { to: 1.0; duration: Math.round(420 * Tk.animScale); easing.type: Easing.InOutSine }
      }

      MText {
        id: actionPillLabel
        renderType: Text.CurveRendering
        anchors.centerIn: parent
        text: root.isArmed
          ? "Click again to " + root.currentAction.title
          : (root.currentAction
            ? (root.dragging ? "Release to " : "Click to ") + root.currentAction.title
            : (root.actions.length > 0 ? "Hover or scroll the dial" : "No actions enabled"))
        color: root.isArmed
          ? root.accentForeground
          : (root.isDanger
            ? Colours.m3onErrorContainer
            : (root.currentAction ? Colours.m3onPrimaryContainer : Colours.m3onSurfaceVariant))
        font.pointSize: 10.5
        weight: 650
        axes: ({ "ROND": 100, "opsz": 14 })

        Behavior on color {
          enabled: !root.immediate
          CAnim {}
        }
      }
    }

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 8
      opacity: 0.78

      Rectangle {
        visible: root.isArmed || root.actions.length > 0
        height: 26
        width: primaryHintText.implicitWidth + 22
        radius: 13
        color: Colours.m3surfaceContainerHigh

        MText {
          id: primaryHintText
          renderType: Text.CurveRendering
          anchors.centerIn: parent
          text: root.isArmed
            ? "Right-click or Esc to cancel"
            : ("Scroll / 1–" + Math.max(1, root.actions.length))
          color: Colours.m3onSurfaceVariant
          font.pointSize: 9
          weight: 550
          axes: ({ "ROND": 100, "opsz": 12 })
        }
      }

      Rectangle {
        visible: !root.isArmed
        height: 26
        width: dismissHintText.implicitWidth + 22
        radius: 13
        color: Colours.m3surfaceContainerHigh

        MText {
          id: dismissHintText
          renderType: Text.CurveRendering
          anchors.centerIn: parent
          text: "Right-click · Esc"
          color: Colours.m3onSurfaceVariant
          font.pointSize: 9
          weight: 550
          axes: ({ "ROND": 100, "opsz": 12 })
        }
      }
    }
  }
}
