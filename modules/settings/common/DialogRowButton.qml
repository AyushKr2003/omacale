import QtQuick
import QtQuick.Layouts
import "../../.."

// The fork's nexus/common/DialogRowButton.qml: the last row of a connected
// list, which lifts off and grows into a dialog in the middle of the page, and
// goes back into its place when that closes. One blob is a rounded rect with
// the jelly's matrix, so it needs no shader.
Item {
  id: root

  property var settings
  property string icon
  property string label
  property string header
  property string acceptLabel
  property bool acceptAllowed: true
  property Component content
  property bool open: false
  signal accepted()

  // What it opens over: the page's view, which stays put under it.
  readonly property Item host: settings && settings.dialogHost ? settings.dialogHost : root
  readonly property real openWidth: Math.min(host.width * 0.8, Tk.sizes.nexusMaxDialogWidth)
  readonly property real openHeight: Math.min(host.height * 0.8, Tk.sizes.nexusMaxDialogHeight)

  // Settings closes it on Escape, and keeps the key cursor in it.
  readonly property Item panel: wrapper
  onOpenChanged: if (settings) settings.dialog = open ? root : settings.dialog === root ? null : settings.dialog
  Component.onDestruction: if (settings && settings.dialog === root) settings.dialog = null

  Layout.fillWidth: true
  implicitHeight: button.implicitHeight
  z: open || moving.running ? 2 : 0

  function reparent() {
    const to = open ? host : root
    const at = wrapper.mapToItem(to, 0, 0), base = to.mapToItem(host, 0, 0)
    wrapper.parent = to
    wrapper.x = at.x
    wrapper.y = at.y
    // The jelly goes by the place in the view, which changing parents doesn't move.
    wrapper.baseX = base.x
    wrapper.baseY = base.y
  }

  MouseArea {
    id: backdrop
    parent: root.open ? root.host : root
    anchors.fill: parent
    enabled: false
    hoverEnabled: enabled
    onClicked: root.open = false
    onWheel: e => e.accepted = true
  }

  BlobDeform {
    id: jelly
    amount: 0.5
    cx: wrapper.baseX + wrapper.x + wrapper.width / 2
    cy: wrapper.baseY + wrapper.y + wrapper.height / 2
  }

  Item {
    id: wrapper
    property real baseX: 0
    property real baseY: 0
    z: 1
    width: root.width
    height: button.implicitHeight
    transform: Matrix4x4 { matrix: jelly.matrixAt(wrapper.width / 2, wrapper.height / 2) }

    states: State {
      name: "open"
      when: root.open
      PropertyChanges {
        backdrop.enabled: true
        elevation.opacity: 1
        button.opacity: 0
        body.opacity: 1
        bg.radius: Tk.rounding.extraLargeIncreased
        bg.bottomLeftRadius: Tk.rounding.extraLargeIncreased
        bg.bottomRightRadius: Tk.rounding.extraLargeIncreased
        wrapper.x: Math.round((root.host.width - root.openWidth) / 2)
        wrapper.y: Math.round((root.host.height - root.openHeight) / 2)
        wrapper.width: root.openWidth
        wrapper.height: root.openHeight
      }
    }
    transitions: Transition {
      id: moving
      SequentialAnimation {
        ScriptAction { script: root.reparent() }
        Anim { properties: "x,y" }
      }
      PropertyAction { property: "enabled" }
      Anim { properties: "opacity,radius,bottomLeftRadius,bottomRightRadius"; type: "effects" }
      Anim { properties: "width,height" }
    }

    Elevation { id: elevation; anchors.fill: parent; radius: bg.radius; level: 4; opacity: 0 }
    Rectangle {
      id: bg
      anchors.fill: parent
      radius: Tk.rounding.extraSmall
      bottomLeftRadius: Tk.rounding.extraLarge
      bottomRightRadius: Tk.rounding.extraLarge
      color: root.open ? Colours.palette.m3surfaceContainerHighest : Colours.m3surfaceContainer
      Behavior on color { CAnim {} }
    }

    RowButton {
      id: button
      anchors.left: parent.left
      anchors.right: parent.right
      // The curve overshoots: never taller than what it sits in.
      height: Math.min(implicitHeight, parent.height)
      color: "transparent"
      last: true
      disabled: root.open
      icon: root.icon
      text: root.label
      onClicked: root.open = true
    }

    Loader {
      id: body
      anchors.fill: parent
      opacity: 0
      active: opacity > 0
      sourceComponent: MouseArea {
        hoverEnabled: true
        onWheel: e => e.accepted = true
        ColumnLayout {
          anchors.fill: parent
          anchors.margins: Tk.padding.extraLarge
          anchors.bottomMargin: Tk.padding.largeIncreased
          spacing: 0

          MText { text: root.header; font.pointSize: Tk.title.large }
          Rectangle { Layout.topMargin: Tk.spacing.medium; Layout.fillWidth: true; implicitHeight: 1; color: Colours.m3outline }
          Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: -Tk.padding.small
            Layout.rightMargin: -Tk.padding.small
            sourceComponent: root.content
          }
          Rectangle { Layout.bottomMargin: Tk.spacing.medium; Layout.fillWidth: true; implicitHeight: 1; color: Colours.m3outline }
          RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: Tk.spacing.extraSmall
            component Choice: IconTextButton {
              type: "text"
              isRound: true
              horizontalPadding: Tk.padding.largeIncreased
              verticalPadding: Tk.padding.medium
            }
            Choice { text: "Cancel"; onClicked: root.open = false }
            Choice { text: root.acceptLabel; disabled: !root.acceptAllowed; onClicked: { root.accepted(); root.open = false } }
          }
        }
      }
    }
  }
}
