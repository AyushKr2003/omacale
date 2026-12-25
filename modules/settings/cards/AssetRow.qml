import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."

// The fork's nexus/pages/assets/AssetRow.qml: a picture of the shell's that
// can be one of your own. `row.key` holds its path ("" is the one Omacale
// brings, `row.bundled`); `row.face` is ~/.face, which Face copies onto.
ConnectedRect {
  id: root
  property var row
  property var settings
  readonly property bool face: !!row.face
  readonly property string path: face ? "" : String(Config.get(row.key) || "")
  readonly property bool customised: face ? Face.there : path !== ""
  readonly property url source: face ? Face.source : path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : Qt.resolvedUrl("../../../" + row.bundled)
  readonly property bool moving: /\.(gif|webp|apng)$/i.test(face ? "" : path || row.bundled)
  Component.onCompleted: if (face) Face.check()

  // Settings may be gone by the time the file is chosen, and this row with
  // it: what takes the path belongs to a service, not to the row.
  function choose() {
    settings.fileRequested(row.title || "Select a profile picture",
      face ? ["png", "jpg", "jpeg", "webp"] : ["gif", "png", "jpg", "jpeg", "webp"],
      face ? Face.set : Config.set.bind(Config, row.key))
  }

  implicitHeight: rl.implicitHeight + Tk.padding.medium * 2
  RowLayout {
    id: rl
    anchors.fill: parent
    anchors.margins: Tk.padding.medium
    anchors.leftMargin: Tk.padding.largeIncreased
    anchors.rightMargin: Tk.padding.largeIncreased
    spacing: Tk.spacing.medium

    Item {
      implicitWidth: Tk.padding.extraExtraLarge
      implicitHeight: implicitWidth
      Rectangle { id: mask; anchors.fill: parent; radius: Tk.rounding.large; visible: false; layer.enabled: true }
      Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: ShaderMaskEffect { maskItem: mask }
        Rectangle { anchors.fill: parent; color: Colours.m3surfaceContainerHigh }
        Loader {
          id: pic
          readonly property bool ready: !!item && item.status === Image.Ready
          anchors.fill: parent
          sourceComponent: root.moving ? gif : still
        }
        MIcon {
          anchors.centerIn: parent
          visible: !pic.ready
          text: root.face ? "person" : "broken_image"
          size: Tk.iconSize.medium
          color: Colours.m3outline
        }
      }
      StateLayer { radius: Tk.rounding.large; onClicked: root.choose() }
      Component { id: gif; AnimatedImage { source: root.source; fillMode: Image.PreserveAspectFit; cache: false } }
      Component {
        id: still
        Image {
          source: root.source
          fillMode: Image.PreserveAspectFit
          sourceSize: Qt.size(Tk.padding.extraExtraLarge * 2, Tk.padding.extraExtraLarge * 2)
          asynchronous: true
          cache: false
        }
      }
    }
    ColumnLayout {
      Layout.fillWidth: true
      spacing: 0
      RowLabel { Layout.fillWidth: true; text: root.row.label; subtext: root.row.subtext || "" }
      MText {
        Layout.fillWidth: true
        text: root.face ? (Face.there ? "~/.face" : "None") : root.path ? Face.short(root.path) : "Shell default"
        color: Colours.m3outline
        font.pointSize: Tk.label.small
        elide: Text.ElideMiddle
      }
    }
    IconButton { type: "tonal"; icon: "folder_open"; onClicked: root.choose() }
    IconButton {
      visible: root.customised
      type: "tonal"
      icon: "restart_alt"
      onClicked: root.face ? Face.clear() : Config.reset(root.row.key)
    }
  }
}
