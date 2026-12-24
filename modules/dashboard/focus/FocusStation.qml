import QtQuick
import QtQuick.Layouts
import "../../.."

// The timer itself (the fork's FocusTab.qml, left card).
GlassCard {
  id: root
  property bool active: false
  property bool presets: false
  readonly property bool study: FocusTimer.phase === "focus"
  readonly property color accent: study ? Colours.m3primary : Colours.m3tertiary
  radius: Tk.rounding.extraLarge

  component Step: Item {
    property string icon
    property int mins
    Layout.preferredWidth: Tk.px(26)
    Layout.preferredHeight: Tk.px(26)
    StateLayer { radius: height / 2; disabled: !FocusTimer.active || FocusTimer.stopwatch; onClicked: FocusTimer.extend(parent.mins) }
    MIcon { anchors.centerIn: parent; text: parent.icon }
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: Tk.padding.large
    spacing: Tk.spacing.small

    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      MShape {
        implicitSize: Tk.px(28)
        shape: FocusTimer.running ? "sunny" : "gem"
        color: root.study ? Colours.m3primaryContainer : Colours.m3tertiaryContainer
        MIcon { anchors.centerIn: parent; text: FocusTimer.mode === "stopwatch" ? "waves" : "timer"; color: root.study ? Colours.m3onPrimaryContainer : Colours.m3onTertiaryContainer }
      }
      MText { text: "Focus"; font.pointSize: Tk.title.medium }
      Item { Layout.fillWidth: true }
      IconButton { type: "tonal"; icon: "tune"; iconSize: Tk.iconSize.small; checked: root.presets; onClicked: root.presets = !root.presets }
      IconButton {
        type: "tonal"
        icon: FocusTimer.mode === "stopwatch" ? "waves" : "timer"
        iconSize: Tk.iconSize.small
        checked: FocusTimer.mode === "stopwatch"
        disabled: !FocusTimer.canSwitchMode
        onClicked: FocusTimer.setMode(checked ? "timer" : "stopwatch")
      }
    }

    RowLayout {
      id: strip
      Layout.fillWidth: true
      Layout.preferredHeight: root.presets ? Tk.px(26) : 0
      visible: Layout.preferredHeight > 0.5
      opacity: root.presets ? 1 : 0
      clip: true
      spacing: Tk.spacing.extraSmall
      Behavior on Layout.preferredHeight { Anim {} }
      Behavior on opacity { Anim { type: "fastEffects" } }
      Repeater {
        model: [{ label: "25m", focus: 25, rest: 5 }, { label: "50m", focus: 50, rest: 10 }, { label: "1h", focus: 60, rest: 10 }, { label: "2h", focus: 120, rest: 15 }, { label: "3h", focus: 180, rest: 15 }]
        FocusChip {
          required property var modelData
          Layout.fillWidth: true
          clickable: true
          text: modelData.label
          disabled: FocusTimer.active
          on: FocusTimer.mode === "timer" && FocusTimer.focusMins === modelData.focus
          onClicked: { FocusTimer.applyPreset(modelData.focus, modelData.rest); root.presets = false }
        }
      }
    }

    PillSwitch {
      Layout.alignment: Qt.AlignHCenter
      options: [{ value: "focus", label: "Study", icon: "menu_book" }, { value: "shortBreak", label: "Short break", icon: "coffee" }, { value: "longBreak", label: "Big break", icon: "weekend" }]
      value: FocusTimer.phase
      accent: root.accent
      onAccent: root.study ? Colours.m3onPrimary : Colours.m3onTertiary
      onPicked: p => FocusTimer.setPhase(p)
    }

    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true
      ColumnLayout {
        anchors.centerIn: parent
        spacing: Tk.spacing.small
        CircularProgress {
          Layout.alignment: Qt.AlignHCenter
          implicitSize: Tk.px(150)
          strokeWidth: Tk.px(7)
          value: FocusTimer.progress
          fgColour: root.accent
          wavy: root.active && FocusTimer.running
          waveDuration: 2200
          Behavior on clampedVal { Anim {} }
          Behavior on fgColour { CAnim {} }
          Column {
            anchors.centerIn: parent
            MText {
              anchors.horizontalCenter: parent.horizontalCenter
              text: FocusTimer.display
              color: root.accent
              font.family: Tk.clock
              font.pointSize: Tk.font(FocusTimer.display.length > 5 ? 21 : 26)
              axes: ({ "wght": 700, "tnum": 1 })
              Behavior on color { CAnim {} }
            }
            MText { anchors.horizontalCenter: parent.horizontalCenter; text: FocusTimer.phaseLabel; color: Colours.m3onSurfaceVariant }
          }
        }
        // Sessions done towards the big break.
        Row {
          Layout.alignment: Qt.AlignHCenter
          spacing: Tk.px(6)
          Repeater {
            model: FocusTimer.cyclesBeforeLongBreak
            Rectangle {
              required property int index
              readonly property bool done: FocusTimer.cycleCount > index
              width: Tk.px(done ? 16 : 6)
              height: Tk.px(6)
              radius: height / 2
              color: done ? Colours.m3primary : Colours.m3secondaryContainer
              Behavior on width { Anim {} }
              Behavior on color { CAnim {} }
            }
          }
        }
      }
    }

    MFlickable {
      id: subjects
      Layout.fillWidth: true
      implicitHeight: Tk.px(24)
      visible: FocusTimer.subjects.length > 0
      flickableDirection: Flickable.HorizontalFlick
      contentWidth: Math.max(width, chips.implicitWidth)
      clip: true
      Row {
        id: chips
        x: Math.max(0, (subjects.width - implicitWidth) / 2)
        spacing: Tk.spacing.extraSmall
        Repeater {
          model: FocusTimer.subjects
          FocusChip {
            required property string modelData
            clickable: true
            text: modelData
            on: FocusTimer.subject === modelData
            onClicked: FocusTimer.setSubject(modelData)
          }
        }
      }
    }

    ButtonRow {
      Layout.fillWidth: true
      spacing: Tk.spacing.extraSmall
      IconButton { fillWidth: true; shapeMorph: true; icon: FocusTimer.running ? "pause" : "play_arrow"; checked: FocusTimer.running; onClicked: FocusTimer.toggle() }
      Rectangle {
        property bool fillWidth: false
        implicitWidth: steps.implicitWidth + Tk.padding.extraSmall * 2
        implicitHeight: Tk.px(36)
        radius: height / 2
        color: Colours.m3surfaceContainerHigh
        opacity: !FocusTimer.active || FocusTimer.stopwatch ? 0.38 : 1
        RowLayout {
          id: steps
          anchors.centerIn: parent
          spacing: 0
          Step { icon: "remove"; mins: -5 }
          MText { text: "5m"; font.pointSize: Tk.label.small; weight: Font.DemiBold }
          Step { icon: "add"; mins: 5 }
        }
      }
      IconButton { type: "tonal"; shapeMorph: true; icon: root.study ? "coffee" : "skip_next"; disabled: !FocusTimer.active; onClicked: FocusTimer.skip() }
      IconButton { type: "tonal"; shapeMorph: true; icon: "restart_alt"; onClicked: FocusTimer.reset() }
    }
  }
}
