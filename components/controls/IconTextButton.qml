import QtQuick
import QtQuick.Layouts
import "../.."

// Caelestia components/controls/IconTextButton.qml (on ButtonBase): a pill
// with an icon and a label. type: "filled" | "tonal" | "text".
Rectangle {
  id: root
  property string icon
  property string text
  property string type: "filled"
  property bool disabled: false
  // A toggle (Caelestia's TextButton.Tonal + checked): m3secondary when on.
  property bool checked: false
  readonly property alias label: label
  // ButtonBase: not round (rounding.large) unless asked, body.small type.
  property bool isRound: false
  property bool shapeMorph: false
  property real shapeMorphExpansion: shapeMorph && state.pressed ? 24 : 0
  Behavior on shapeMorphExpansion { Anim { type: "fastSpatial" } }
  property real fontSize: Tk.body.small
  property int horizontalPadding: Tk.padding.medium
  property int verticalPadding: Tk.padding.small
  property bool fillWidth: false
  // The tonal pill's own colour, for one that sits on glass.
  property color tonalColour: Colours.m3secondaryContainer
  signal clicked()

  readonly property color onColour: disabled ? Qt.alpha(Colours.m3onSurface, 0.38)
    : checked ? Colours.m3onSecondary
    : type === "filled" ? Colours.m3onPrimary : type === "tonal" ? Colours.m3onSecondaryContainer : Colours.m3primary

  implicitWidth: row.implicitWidth + horizontalPadding * 2
  implicitHeight: row.implicitHeight + verticalPadding * 2
  radius: state.pressed ? Tk.rounding.small : isRound ? height / 2 * Math.min(1, Tk.clamp(Tk.scaleCfg.rounding, 0, 4)) : Tk.rounding.large
  color: type === "text" ? "transparent" : disabled ? Qt.alpha(Colours.m3onSurface, 0.1)
    : checked ? Colours.m3secondary
    : type === "filled" ? Colours.m3primary : tonalColour
  Behavior on radius { Anim { type: "effects" } }
  Behavior on color { CAnim {} }

  StateLayer {
    id: state
    color: root.onColour
    shapeMorph: root.shapeMorph
    disabled: root.disabled
    onClicked: root.clicked()
  }
  RowLayout {
    id: row
    anchors.centerIn: parent
    spacing: Tk.spacing.small
    MIcon {
      Layout.alignment: Qt.AlignVCenter
      // No icon: Caelestia's TextButton.
      visible: root.icon !== ""
      text: root.icon
      size: Math.round(root.fontSize * 1.2)
      color: root.onColour
    }
    MText {
      id: label
      Layout.alignment: Qt.AlignVCenter
      // IconTextButton's 1px nudge; a bare TextButton centres its label.
      Layout.topMargin: root.icon !== "" ? 1 : 0
      text: root.text
      color: root.onColour
      font.pointSize: root.fontSize
    }
  }
}
