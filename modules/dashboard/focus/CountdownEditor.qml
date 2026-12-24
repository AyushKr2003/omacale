import QtQuick
import QtQuick.Layouts
import "../../.."

// A new countdown: what for, and the day.
GlassCard {
  id: root
  property string day: ""
  readonly property bool valid: name.text.trim() !== "" && day !== ""
  signal closed()
  radius: Tk.rounding.extraLarge

  function begin() { name.text = ""; day = "" }
  function takeFocus() { name.forceActiveFocus() }
  function add() {
    if (!valid) return
    FocusLedger.addCountdown(name.text, day)
    closed()
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: Tk.padding.medium
    spacing: Tk.spacing.medium
    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      IconButton { type: "tonal"; icon: "arrow_back"; iconSize: Tk.iconSize.small; onClicked: root.closed() }
      MText { Layout.fillWidth: true; text: "New countdown"; font.pointSize: Tk.title.small }
      IconButton { icon: "check"; iconSize: Tk.iconSize.small; disabled: !root.valid; onClicked: root.add() }
    }
    Rectangle {
      Layout.fillWidth: true
      implicitHeight: Tk.px(44)
      radius: Tk.rounding.medium
      color: Colours.m3surfaceContainerHigh
      MTextField {
        id: name
        anchors.fill: parent
        anchors.leftMargin: Tk.padding.medium
        anchors.rightMargin: Tk.padding.medium
        clip: true
        maximumLength: 100
        font.pointSize: Tk.body.medium
        onAccepted: root.add()
        Keys.onEscapePressed: root.closed()
      }
      MText { visible: name.text === "" && name.preeditText === ""; anchors.verticalCenter: parent.verticalCenter; x: Tk.padding.medium; text: "Exam or milestone"; font.pointSize: Tk.body.medium; color: Colours.m3onSurfaceVariant }
    }
    MText {
      text: root.day === "" ? "Pick the day" : Qt.formatDate(new Date(root.day + "T12:00:00"), "dddd, MMMM d, yyyy")
      color: root.day === "" ? Colours.m3onSurfaceVariant : Colours.m3primary
    }
    TodoDatePicker {
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.maximumHeight: Tk.px(300)
      value: root.day
      onPicked: d => { root.day = d; root.takeFocus() }
      onCancelled: root.closed()
    }
    Item { Layout.fillHeight: true }
  }
}
