import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "../../.."

// Per-theme tuning for the Omarchy palette (core/ColourTune.js): a toggle
// row when off, joined with sliders, accent swatches, second-accent choice
// and Auto-tune / Reset actions when on.
ColumnLayout {
  id: root
  property var settings
  property var row
  property bool first: false
  property bool last: false
  spacing: Tk.spacing.extraSmall / 2

  readonly property var tune: Colours.tune
  readonly property bool active: tune !== null
  readonly property string themeLabel: Colours.themeName || "this theme"
  readonly property string accent: tune ? tune.accent : ""

  RowToggle {
    Layout.fillWidth: true
    first: root.first
    last: root.last && !root.active
    text: "Tune colours"
    subtext: "Only for " + root.themeLabel + "; saved in Omacale, the theme's files are untouched"
    checked: root.active
    disabled: !Colours.themeName
    onToggled: c => c ? Colours.startTune() : Colours.resetTune()
  }

  TuneSlider {
    Layout.fillWidth: true
    visible: root.active
    label: "Panel darkness"
    tuneKey: "panel"
    value: root.tune ? root.tune.panel : 0.5
  }

  TuneSlider {
    Layout.fillWidth: true
    visible: root.active
    label: "Panel tint"
    tuneKey: "tint"
    value: root.tune ? root.tune.tint : 0.25
  }

  TuneSlider {
    Layout.fillWidth: true
    visible: root.active
    label: "Accent softness"
    tuneKey: "soft"
    value: root.tune ? root.tune.soft : 0.3
  }

  TuneSlider {
    Layout.fillWidth: true
    visible: root.active && Colours.transparent && !Colours.glass
    label: "Panel solidity"
    tuneKey: "solid"
    value: root.tune ? root.tune.solid : 0
  }

  // Accent colour: Theme, theme swatches, or custom hex (as SeedPicker.qml).
  ConnectedRect {
    Layout.fillWidth: true
    visible: root.active
    first: false
    last: false
    implicitHeight: accentCol.implicitHeight + Tk.padding.largeIncreased * 2

    ColumnLayout {
      id: accentCol
      anchors.fill: parent
      anchors.margins: Tk.padding.largeIncreased
      spacing: Tk.spacing.large

      RowLayout {
        Layout.fillWidth: true
        RowLabel {
          Layout.fillWidth: true
          text: "Accent colour"
          subtext: root.accent === "" ? "Following the Omarchy theme accent" : "Custom " + root.accent.toUpperCase()
        }
        Rectangle {
          width: Tk.px(132); height: Tk.px(36); radius: height / 2
          color: Colours.m3surfaceContainerHighest
          border.width: hex.activeFocus ? 2 : 0
          border.color: Colours.m3primary
          Row {
            anchors.fill: parent
            anchors.leftMargin: Tk.padding.medium
            spacing: Tk.spacing.small
            MIcon { anchors.verticalCenter: parent.verticalCenter; text: "tag"; size: Tk.iconSize.small; color: Colours.m3onSurfaceVariant }
            MTextField {
              id: hex
              anchors.verticalCenter: parent.verticalCenter
              width: Tk.px(80)
              text: root.accent.replace("#", "")
              maximumLength: 6
              font.family: Tk.mono; font.pointSize: Tk.body.small
              validator: RegularExpressionValidator { regularExpression: /[0-9a-fA-F]{0,6}/ }
              onEditingFinished: Colours.setTune({ accent: text.length === 6 ? "#" + text.toLowerCase() : "" }, true)
              MText { visible: !hex.text; text: "auto"; color: Colours.m3outline; anchors.verticalCenter: parent.verticalCenter }
            }
          }
        }
      }

      Flow {
        Layout.fillWidth: true
        spacing: Tk.spacing.medium
        Swatch { colour: Commons.Color.accent; value: ""; label: "Theme"; icon: "auto_awesome" }
        Repeater {
          model: Colours.themeSwatches
          Swatch { required property var modelData; colour: modelData.color; value: modelData.color.toLowerCase(); label: modelData.name }
        }
      }
    }
  }

  RowSelect {
    Layout.fillWidth: true
    visible: root.active
    first: false
    last: false
    settings: root.settings
    row: ({
      label: "Second accent",
      subtext: "How the tertiary accent colour is chosen",
      options: [
        { value: "match", label: "Matching" },
        { value: "contrast", label: "Contrasting" },
        { value: "theme", label: "Theme's" }
      ]
    })
    value: root.tune ? root.tune.second : "match"
    onPicked: v => Colours.setTune({ second: v }, true)
  }

  ConnectedRect {
    Layout.fillWidth: true
    visible: root.active
    first: false
    last: root.last
    implicitHeight: actions.implicitHeight + Tk.padding.medium * 2

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Tk.padding.largeIncreased
      anchors.rightMargin: Tk.padding.largeIncreased
      spacing: Tk.spacing.medium

      RowLabel {
        Layout.fillWidth: true
        text: "Palette actions"
        subtext: "Re-tune from this theme and wallpaper, or drop the tune"
      }
      ButtonRow {
        id: actions
        spacing: Tk.spacing.small
        IconTextButton {
          type: "tonal"
          isRound: true
          shapeMorph: true
          icon: "auto_awesome"
          text: "Auto-tune"
          onClicked: Colours.startTune()
        }
        IconTextButton {
          type: "tonal"
          isRound: true
          shapeMorph: true
          icon: "restart_alt"
          text: "Reset"
          onClicked: Colours.resetTune()
        }
      }
    }
  }

  component TuneSlider: ConnectedRect {
    id: ts
    property string label
    property string tuneKey
    property real value: 0
    first: false
    last: false
    implicitHeight: tsCol.implicitHeight + Tk.padding.large + Tk.padding.largeIncreased

    function send(f, commit) {
      const v = Number(Math.max(0, Math.min(1, Math.round(f * 100) / 100)).toFixed(2))
      const patch = {}
      patch[ts.tuneKey] = v
      Colours.setTune(patch, commit)
    }

    ColumnLayout {
      id: tsCol
      anchors.fill: parent
      anchors.leftMargin: Tk.padding.largeIncreased
      anchors.rightMargin: Tk.padding.largeIncreased
      anchors.topMargin: Tk.padding.large
      anchors.bottomMargin: Tk.padding.largeIncreased
      spacing: Tk.spacing.medium

      RowLayout {
        Layout.fillWidth: true
        spacing: Tk.spacing.small
        RowLabel { Layout.fillWidth: true; text: ts.label }
        MText { text: Math.round(ts.value * 100) + "%"; color: Colours.m3outline }
      }
      MSlider {
        id: slider
        Layout.fillWidth: true
        implicitHeight: Tk.padding.medium * 2
        radius: Tk.rounding.small
        value: ts.value
        // The release may still count as dragging when it reports its value,
        // so the end of the drag is what saves.
        onMoved: v => ts.send(v, !slider.dragging)
        onDraggingChanged: if (!dragging) Colours.commitTune()
        WheelHandler { onWheel: e => ts.send(ts.value + (e.angleDelta.y > 0 ? 0.05 : -0.05), true) }
      }
    }
  }

  component Swatch: Item {
    id: sw
    property color colour
    property string value
    property string label
    property string icon: ""
    readonly property bool selected: root.accent.toLowerCase() === value
    width: Tk.px(56); height: Tk.px(62)
    Rectangle {
      id: ring
      anchors.horizontalCenter: parent.horizontalCenter
      width: Tk.px(44); height: Tk.px(44)
      radius: sw.selected ? Tk.rounding.medium : width / 2
      color: "transparent"
      border.width: sw.selected ? 2 : 0
      border.color: Colours.m3primary
      Behavior on radius { Anim {} }
      Rectangle {
        anchors.centerIn: parent
        width: sw.selected ? Tk.px(32) : Tk.px(40); height: width
        radius: sw.selected ? Tk.rounding.small : width / 2
        color: sw.colour
        Behavior on width { Anim {} }
        Behavior on radius { Anim {} }
        MIcon {
          anchors.centerIn: parent
          visible: sw.selected || sw.icon !== ""
          text: sw.selected ? "check" : sw.icon
          size: Tk.iconSize.small
          weight: 700
          color: Qt.color(sw.colour).hslLightness > 0.55 ? "#1a1a1a" : "#ffffff"
        }
      }
      StateLayer {
        color: Colours.m3primary
        radius: ring.radius
        onClicked: Colours.setTune({ accent: sw.value }, true)
      }
    }
    MText {
      anchors.top: ring.bottom
      anchors.topMargin: Tk.px(2)
      anchors.horizontalCenter: parent.horizontalCenter
      text: sw.label
      font.pointSize: Tk.label.small
      color: sw.selected ? Colours.m3primary : Colours.m3onSurfaceVariant
    }
  }
}
