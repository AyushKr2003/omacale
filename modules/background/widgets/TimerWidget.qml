import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/FocusMath.js" as M

// The fork's widgets/TimersWidget.qml, on FocusTimer. Its two tabs are the
// timer's own two modes here, so what shows is always what runs.
Item {
  id: root
  property var card
  readonly property color accent: FocusTimer.stopwatch ? Colours.m3secondary : FocusTimer.phase === "focus" ? Colours.m3primary : Colours.m3tertiary
  readonly property string word: FocusTimer.phase !== "focus" ? "Break" : FocusTimer.running ? (FocusTimer.stopwatch ? "Running" : "Focus") : FocusTimer.active ? "Paused" : "Ready"
  readonly property bool idle: !FocusTimer.active && !FocusTimer.stopwatch
  // Under way: 5 minutes more or less of this. Idle: a longer or shorter
  // session from now on.
  function step(d) { if (idle) Config.set("focus.focusMins", FocusTimer.clamp(FocusTimer.focusMins + d, 5, 180)); else FocusTimer.extend(d) }

  component Ring: CircularProgress {
    id: ring
    property real side: 96
    property real stroke: 6
    property real digits: 18
    implicitSize: root.card.px(side)
    strokeWidth: root.card.px(stroke)
    value: FocusTimer.progress
    wavy: root.visible && FocusTimer.running && !GameMode.enabled
    fgColour: root.accent
    bgColour: root.card.track
    Behavior on fgColour { CAnim {} }
    Column {
      anchors.centerIn: parent
      MText { anchors.horizontalCenter: parent.horizontalCenter; text: FocusTimer.display; font.family: Tk.clock; font.pointSize: root.card.pt(Tk.font(FocusTimer.display.length > 5 ? ring.digits * 0.78 : ring.digits)); axes: ({ "tnum": 1 }); weight: Font.Bold }
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2
        MIcon { anchors.verticalCenter: parent.verticalCenter; text: FocusTimer.running ? "pause" : "play_arrow"; fill: 1; size: root.card.pt(Tk.iconSize.small * 0.85); color: root.accent }
        MText { anchors.verticalCenter: parent.verticalCenter; text: root.word; font.pointSize: root.card.pt(Tk.label.small * 0.9); color: Colours.m3onSurfaceVariant }
      }
    }
    StateLayer { radius: width / 2; onClicked: FocusTimer.toggle() }
  }
  component Btn: IconButton { iconSize: root.card.pt(Tk.iconSize.small); padding: root.card.px(7); shapeMorph: true }
  component Pick: FocusChip { clickable: true; fill: root.card.inner }
  component Modes: Row {
    spacing: root.card.px(4)
    Pick { text: "Timer"; on: FocusTimer.mode === "timer"; disabled: !on && !FocusTimer.canSwitchMode; onClicked: FocusTimer.setMode("timer") }
    Pick { text: "Stopwatch"; on: FocusTimer.mode === "stopwatch"; disabled: !on && !FocusTimer.canSwitchMode; onClicked: FocusTimer.setMode("stopwatch") }
  }
  component Steps: Row {
    spacing: root.card.px(4)
    opacity: FocusTimer.stopwatch ? 0.38 : 1
    Btn { type: "text"; icon: "remove"; disabled: FocusTimer.stopwatch; onClicked: root.step(-5) }
    MText { anchors.verticalCenter: parent.verticalCenter; width: root.card.px(38); horizontalAlignment: Text.AlignHCenter; text: (root.idle ? FocusTimer.focusMins : Math.round(FocusTimer.phaseTotal / 60)) + "m"; font.pointSize: root.card.pt(Tk.label.medium); weight: Font.DemiBold }
    Btn { type: "text"; icon: "add"; disabled: FocusTimer.stopwatch; onClicked: root.step(5) }
  }
  component Controls: ButtonRow {
    Layout.fillWidth: true
    spacing: root.card.px(4)
    Btn { fillWidth: true; icon: FocusTimer.running ? "pause" : "play_arrow"; checked: FocusTimer.running; onClicked: FocusTimer.toggle() }
    Btn { type: "tonal"; icon: "skip_next"; disabled: !FocusTimer.active; onClicked: FocusTimer.skip() }
    Btn { type: "tonal"; icon: "replay"; onClicked: FocusTimer.reset() }
  }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "1x2" ? wide : root.card.size === "2x2" ? big : tile
  }
  // The ring takes all the room the shape leaves; tapping it starts and pauses.
  Component {
    id: tile
    Item {
      CircularProgress {
        id: face
        anchors.centerIn: parent
        implicitSize: Math.max(Tk.px(40), root.card.room)
        strokeWidth: Math.max(4, root.card.px(6))
        value: FocusTimer.progress
        wavy: root.visible && FocusTimer.running && !GameMode.enabled
        fgColour: root.accent
        bgColour: root.card.track
        Behavior on fgColour { CAnim {} }
        ColumnLayout {
          anchors.centerIn: parent
          width: Math.max(24, face.width - face.strokeWidth * 2 - root.card.px(10))
          spacing: 1
          MText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: FocusTimer.display
            font.family: Tk.clock
            font.pointSize: root.card.digits((root.card.shaped ? 17 : 21) * (FocusTimer.display.length > 5 ? 0.78 : 1), 11)
            axes: ({})
            weight: Font.Bold
          }
          // As wide as the digits' line, which leaves the state under them and
          // the icon out at the ring.
          RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: parent.width
            spacing: root.card.gap(2)
            MIcon { text: FocusTimer.running ? "pause" : "play_arrow"; size: root.card.pt(Tk.iconSize.small, 0.82); color: root.accent }
            MText {
              Layout.minimumWidth: 0
              elide: Text.ElideRight
              text: root.word
              font.pointSize: root.card.pt(Tk.label.small, 0.84)
              weight: Font.Medium
              color: Colours.m3onSurfaceVariant
            }
          }
        }
        StateLayer { radius: width / 2; onClicked: FocusTimer.toggle() }
      }
    }
  }
  Component {
    id: wide
    RowLayout {
      spacing: root.card.px(12)
      Ring { side: 112 }
      ColumnLayout {
        spacing: root.card.px(4)
        Modes {}
        Item { Layout.fillHeight: true }
        Steps { Layout.alignment: Qt.AlignHCenter }
        Item { Layout.fillHeight: true }
        Controls {}
      }
    }
  }
  Component {
    id: big
    ColumnLayout {
      spacing: root.card.px(8)
      RowLayout {
        Modes {}
        Item { Layout.fillWidth: true }
        FocusChip { icon: "local_fire_department"; text: M.human(FocusLedger.todaySecs); fill: root.card.tone(Colours.m3primaryContainer); accent: Colours.m3onPrimaryContainer }
      }
      Item { Layout.fillWidth: true; Layout.fillHeight: true; Ring { anchors.centerIn: parent; side: 156; stroke: 8; digits: 27 } }
      RowLayout {
        Layout.fillWidth: true
        Steps {}
        Item { Layout.fillWidth: true }
        Repeater {
          model: [15, 25, 50]
          Pick {
            required property int modelData
            text: modelData + "m"
            on: FocusTimer.mode === "timer" && FocusTimer.focusMins === modelData
            disabled: !root.idle
            onClicked: Config.set("focus.focusMins", modelData)
          }
        }
      }
      Controls {}
    }
  }
}
