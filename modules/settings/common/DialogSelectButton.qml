import QtQuick
import "../../.."

// The fork's nexus/common/DialogSelectButton.qml: a DialogRowButton whose
// dialog is a list to pick one thing from.
DialogRowButton {
  id: root

  property var options: []         // [{ id, label }]
  property string selected: ""
  signal chosen(string id)

  onOpenChanged: if (open) selected = ""
  onAccepted: chosen(selected)
  acceptAllowed: selected !== ""

  content: Component {
    FadeListView {
      topMargin: Tk.padding.large
      bottomMargin: Tk.padding.large
      model: root.options
      delegate: Rectangle {
        id: option
        required property var modelData
        readonly property bool on: root.selected === modelData.id
        // A 1px margin, or the layer cuts the edges off.
        x: 1
        width: ListView.view.width - 2
        implicitHeight: name.implicitHeight + Tk.padding.medium * 2
        radius: press.pressed ? Tk.rounding.extraSmall : on ? Tk.rounding.largeIncreased : Tk.rounding.medium
        color: Qt.alpha(Colours.m3tertiaryContainer, on ? 1 : 0)
        Behavior on radius { Anim { type: "slowEffects" } }
        Behavior on color { CAnim {} }

        StateLayer {
          id: press
          color: option.on ? Colours.m3onTertiaryContainer : Colours.m3onSurface
          onClicked: root.selected = option.modelData.id
        }
        MText {
          id: name
          anchors.left: parent.left
          anchors.right: option.on ? tick.left : parent.right
          anchors.leftMargin: Tk.padding.large
          anchors.rightMargin: option.on ? Tk.spacing.medium : Tk.padding.large
          anchors.verticalCenter: parent.verticalCenter
          text: option.modelData.label
          color: option.on ? Colours.m3onTertiaryContainer : Colours.m3onSurface
          elide: Text.ElideRight
        }
        MIcon {
          id: tick
          anchors.right: parent.right
          anchors.rightMargin: Tk.padding.large
          anchors.verticalCenter: parent.verticalCenter
          text: "check"
          size: Tk.iconSize.medium
          color: Colours.m3onTertiaryContainer
          opacity: option.on ? 1 : 0
          Behavior on opacity { Anim { type: "slowEffects" } }
        }
      }
    }
  }
}
