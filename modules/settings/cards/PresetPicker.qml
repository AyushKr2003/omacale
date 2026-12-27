import QtQuick
import QtQuick.Layouts
import qs.Commons as Commons
import "../../.."

// Settings › Presets: selectable Default and Winter cards. Picking a preset
// writes only `preset.active`, leaving every user colour and setting intact.
RowLayout {
  id: root
  property var settings
  property var row
  property bool first: false
  property bool last: false
  spacing: Tk.spacing.medium

  readonly property color storedSeed: /^#[0-9a-fA-F]{6}$/.test(Config.o.appearance.seed)
    ? Config.o.appearance.seed
    : Commons.Color.accent

  PresetCard {
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    value: "default"
    name: "Default"
    description: "Your own colours and settings"
    selected: !Preset.winter
    previewBg: Colours.m3surfaceContainerHighest
    swatches: !Preset.winter
      ? [Colours.m3primary, Colours.m3secondary, Colours.m3tertiary, Colours.m3surfaceContainerLow]
      : [root.storedSeed, Commons.Color.popups.background, Commons.Color.popups.text, Colours.m3outlineVariant]
  }

  PresetCard {
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    value: "winter"
    name: "Winter"
    description: "Icy blue scheme and falling snow"
    selected: Preset.winter
    previewBg: Colours.light ? "#e3f2fa" : "#102330"
    icon: "ac_unit"
    iconColor: Colours.light ? "#1f6f99" : "#b8e3f5"
    swatches: ["#8ecae6", "#219ebc", "#d6eef8", "#023047"]
  }

  component PresetCard: Rectangle {
    id: card
    property string value
    property string name
    property string description
    property bool selected: false
    property color previewBg
    property var swatches: []
    property string icon: ""
    property color iconColor: Colours.m3onSurface

    implicitHeight: inner.implicitHeight + Tk.padding.large * 2
    radius: Tk.rounding.large
    color: card.selected ? Colours.m3primaryContainer : Colours.m3surfaceContainer
    border.width: card.selected ? 2 : 1
    border.color: card.selected ? Colours.m3primary : Colours.m3outlineVariant
    Behavior on color { CAnim {} }
    Behavior on border.color { CAnim {} }

    StateLayer {
      color: card.selected ? Colours.m3onPrimaryContainer : Colours.m3onSurface
      onClicked: Config.set("preset.active", card.value)
    }

    ColumnLayout {
      id: inner
      anchors.fill: parent
      anchors.margins: Tk.padding.large
      spacing: Tk.spacing.medium

      Rectangle {
        Layout.fillWidth: true
        implicitHeight: Tk.px(72)
        radius: Tk.rounding.medium
        color: card.previewBg
        border.width: 1
        border.color: Qt.alpha(Colours.m3outlineVariant, 0.5)

        RowLayout {
          anchors.centerIn: parent
          spacing: Tk.spacing.medium

          MIcon {
            visible: card.icon !== ""
            text: card.icon
            size: Tk.iconSize.large
            color: card.iconColor
          }

          Row {
            spacing: Tk.spacing.extraSmall
            Repeater {
              model: card.swatches
              Rectangle {
                required property color modelData
                width: Tk.px(24)
                height: Tk.px(24)
                radius: width / 2
                color: modelData
                border.width: 1
                border.color: Qt.alpha(Colours.m3outline, 0.35)
              }
            }
          }
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: Tk.spacing.small
        MText {
          Layout.fillWidth: true
          text: card.name
          font.pointSize: Tk.title.small
          weight: Font.Medium
          color: card.selected ? Colours.m3onPrimaryContainer : Colours.m3onSurface
          elide: Text.ElideRight
        }
        MIcon {
          visible: card.selected
          text: "check_circle"
          fill: 1
          size: Tk.iconSize.medium
          color: Colours.m3primary
        }
      }

      MText {
        Layout.fillWidth: true
        text: card.description
        font.pointSize: Tk.body.small
        color: card.selected ? Colours.m3onPrimaryContainer : Colours.m3onSurfaceVariant
        elide: Text.ElideRight
      }
    }
  }
}
