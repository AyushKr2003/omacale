import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/EditorModel.js" as E

// The popover beside whatever is picked while the desktop is arranged: the
// fork's WidgetQuickPopover.qml, ClockQuickPopover.qml and
// LyricsQuickPopover.qml in one. What it shows is `rows` (EditorModel.js);
// WidgetEditor, ClockEditor and LyricsEditor say what they read and write.
Item {
  id: root
  property Item card
  property var area
  property string icon
  property string title
  property string subtitle
  property string shape: "cookie9"
  property var rows: []
  property var read: row => undefined
  property var write: (row, value) => {}
  property var shows: row => !row.when || row.when.values.indexOf(String(read({ id: row.when.id }))) >= 0
  // The badge by "Surface": Hyprland's blur behind the plate.
  property bool blurred: true
  // The Settings page behind "More in Settings".
  property string page
  property bool multi: false
  property bool custom: false          // dragged off its preset position

  signal blurToggled()
  signal fileWanted(string title)
  signal hideRequested()
  signal duplicateRequested()
  signal removeRequested()
  signal centerRequested()
  signal resetPositionRequested()

  property Item typingIn: null
  readonly property bool typing: !!typingIn
  function flush() { if (typingIn) typingIn.flush() }
  function close() { flush(); DeskWidgets.selected = "" }

  // WidgetMetrics' popover tones.
  readonly property color plate: Colours.light ? Colours.palette.m3surfaceContainerHigh : Qt.tint(Colours.palette.m3surfaceContainerHigh, Qt.alpha(Colours.m3secondaryContainer, 0.42))
  readonly property color inner: Colours.light ? Qt.alpha(Colours.palette.m3surfaceContainerHigh, 0.7) : Qt.alpha(Colours.m3secondaryContainer, 0.34)
  readonly property color innerStrong: Colours.light ? Qt.alpha(Colours.palette.m3surfaceContainerHighest, 0.85)
    : Qt.tint(Qt.alpha(Colours.m3secondaryContainer, 0.68), Qt.alpha(Colours.m3primary, 0.08))
  function roleColour(role) {
    if (role === "white") return "#ffffff"
    return Colours["m3" + role] || Colours.m3primary
  }

  readonly property var spot: card ? E.placeBeside({ x: card.x, y: card.y, w: card.width, h: card.height }, width, height, area, Tk.spacing.medium) : ({ x: 0, y: 0 })
  x: spot.x
  y: spot.y
  width: Tk.px(320)
  height: Math.min(Math.max(Tk.px(240), area.bottom - area.top), col.implicitHeight + Tk.padding.large * 2)

  component Head: MText { font.pointSize: Tk.label.small; weight: Font.DemiBold; color: Colours.m3onSurfaceVariant; elide: Text.ElideRight }
  component Label: MText { font.pointSize: Tk.label.small; color: Colours.m3onSurface; elide: Text.ElideRight }
  component Pill: Rectangle {
    id: pill
    property string text
    property string icon
    property bool on: false
    property bool accent: false
    property color ink: on ? (accent ? Colours.m3onPrimaryContainer : Colours.m3onSecondaryContainer) : Colours.m3onSurface
    property bool disabled: false
    signal clicked()
    implicitWidth: Math.round(pillRow.implicitWidth + Tk.padding.medium * 2)
    implicitHeight: Tk.px(26)
    radius: height / 2
    color: on ? (accent ? Colours.m3primaryContainer : Colours.m3secondaryContainer) : root.innerStrong
    border.width: on ? 1 : 0
    border.color: accent ? Colours.m3primary : Colours.m3secondary
    opacity: disabled ? 0.45 : 1
    Row {
      id: pillRow
      anchors.centerIn: parent
      spacing: pill.icon && pill.text ? Tk.px(5) : 0
      MIcon { visible: pill.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: pill.icon; size: Tk.iconSize.small; color: pill.ink }
      MText { visible: pill.text !== ""; anchors.verticalCenter: parent.verticalCenter; text: pill.text; font.pointSize: Tk.label.small; weight: pill.on ? Font.Bold : Font.Medium; color: pill.ink }
    }
    StateLayer { radius: pill.radius; disabled: pill.disabled; onClicked: pill.clicked() }
  }

  Elevation { anchors.fill: panel; radius: panel.radius; level: 3 }
  Rectangle {
    id: panel
    anchors.fill: parent
    radius: Tk.rounding.extraLarge
    color: root.plate
    border.width: 1
    border.color: Colours.m3outlineVariant
    // Nothing on it reaches what is behind.
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onWheel: e => e.accepted = true }

    MFlickable {
      id: flick
      anchors.fill: parent
      anchors.margins: Tk.padding.large
      clip: true
      contentHeight: col.implicitHeight

      ColumnLayout {
        id: col
        width: flick.width
        spacing: Tk.spacing.medium

        RowLayout {
          Layout.fillWidth: true
          spacing: Tk.spacing.small
          Item {
            Layout.preferredWidth: Tk.px(32)
            Layout.preferredHeight: Tk.px(32)
            MShape { visible: root.shape !== "rounded"; anchors.fill: parent; shape: visible ? root.shape : "circle"; color: Colours.m3primaryContainer }
            Rectangle { visible: root.shape === "rounded"; anchors.fill: parent; radius: Tk.rounding.small; color: Colours.m3primaryContainer }
            MIcon { anchors.centerIn: parent; text: root.icon; size: Tk.iconSize.small; color: Colours.m3onPrimaryContainer }
          }
          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0
            MText { Layout.fillWidth: true; text: root.title; font.pointSize: Tk.title.small; weight: Font.DemiBold; elide: Text.ElideRight }
            MText { Layout.fillWidth: true; text: root.subtitle; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant; elide: Text.ElideRight }
          }
          IconButton { type: "text"; icon: "close"; onClicked: root.close() }
        }

        Repeater {
          model: root.rows
          Loader {
            id: slot
            required property var modelData
            readonly property var now: root.read(modelData)
            readonly property bool dim: !!modelData.needs && !root.read({ id: modelData.needs })
            function put(v) { root.write(modelData, v) }
            Layout.fillWidth: true
            visible: root.shows(modelData)
            sourceComponent: ({ chips: chips, segments: segments, shapes: shapes, swatches: swatches, toggle: toggle, slider: slider,
              stepper: stepper, position: position, text: text, file: file, head: head })[modelData.type]

            Component { id: head; Head { text: slot.modelData.label } }

            Component {
              id: chips
              ColumnLayout {
                spacing: Tk.spacing.extraSmall
                RowLayout {
                  Layout.fillWidth: true
                  Head { Layout.fillWidth: true; text: slot.modelData.label }
                  Pill {
                    visible: !!slot.modelData.badge
                    implicitHeight: Tk.px(22)
                    text: root.blurred ? "Glass blur: On" : "Glass blur: Off"
                    ink: root.blurred ? Colours.m3onSurface : Colours.m3onTertiaryContainer
                    color: root.blurred ? root.innerStrong : Colours.m3tertiaryContainer
                    onClicked: root.blurToggled()
                  }
                }
                Flow {
                  Layout.fillWidth: true
                  spacing: Tk.spacing.small
                  Repeater {
                    model: slot.modelData.options
                    Pill {
                      required property var modelData
                      text: modelData.label
                      accent: !!slot.modelData.accent
                      on: String(slot.now) === modelData.value
                      onClicked: slot.put(modelData.value)
                    }
                  }
                }
              }
            }

            Component {
              id: segments
              ColumnLayout {
                spacing: Tk.spacing.extraSmall
                Head { Layout.fillWidth: true; text: slot.modelData.label }
                Rectangle {
                  Layout.fillWidth: true
                  implicitHeight: Tk.px(32)
                  radius: height / 2
                  color: root.innerStrong
                  Row {
                    id: segRow
                    anchors.fill: parent
                    anchors.margins: Tk.px(3)
                    spacing: Tk.px(3)
                    Repeater {
                      model: slot.modelData.options
                      Pill {
                        required property var modelData
                        width: (segRow.width - segRow.spacing * (slot.modelData.options.length - 1)) / slot.modelData.options.length
                        height: segRow.height
                        text: modelData.label
                        icon: modelData.icon
                        on: String(slot.now) === modelData.value
                        color: on ? Colours.m3secondaryContainer : "transparent"
                        onClicked: slot.put(modelData.value)
                      }
                    }
                  }
                }
              }
            }

            Component {
              id: shapes
              ColumnLayout {
                spacing: Tk.spacing.small
                Head { text: slot.modelData.label }
                Grid {
                  id: grid
                  Layout.fillWidth: true
                  columns: 6
                  spacing: Tk.px(6)
                  readonly property int tile: Math.floor((width - spacing * (columns - 1)) / columns)
                  Repeater {
                    model: slot.modelData.options
                    Rectangle {
                      id: tile
                      required property var modelData
                      readonly property string outline: modelData.shape || modelData.value
                      readonly property bool on: slot.now === modelData.value
                      readonly property color ink: on ? Colours.m3primary : Colours.m3onSurfaceVariant
                      width: grid.tile
                      height: Math.min(width, Tk.px(42))
                      radius: Tk.rounding.medium
                      color: on ? Colours.m3primaryContainer : root.innerStrong
                      border.width: on ? 1.5 : 0
                      border.color: Colours.m3primary
                      MShape { visible: tile.outline !== "rounded"; anchors.centerIn: parent; width: Tk.px(24); height: width; implicitSize: width; shape: visible ? tile.outline : "circle"; color: tile.ink }
                      Rectangle { visible: tile.outline === "rounded"; anchors.centerIn: parent; width: Tk.px(22); height: width; radius: Tk.px(6); color: tile.ink }
                      StateLayer { radius: tile.radius; onClicked: slot.put(tile.modelData.value) }
                    }
                  }
                }
              }
            }

            Component {
              id: swatches
              ColumnLayout {
                spacing: Tk.spacing.extraSmall
                RowLayout {
                  Layout.fillWidth: true
                  Head { Layout.fillWidth: true; text: slot.modelData.label }
                  MText { text: E.labelOf(slot.modelData.options, String(slot.now)); font.pointSize: Tk.label.small; color: Colours.m3primary }
                }
                Flow {
                  Layout.fillWidth: true
                  spacing: Tk.spacing.small
                  Repeater {
                    model: slot.modelData.options
                    Rectangle {
                      id: swatch
                      required property var modelData
                      readonly property bool on: String(slot.now) === modelData.value
                      width: Tk.px(28)
                      height: width
                      radius: width / 2
                      color: on ? Colours.m3primaryContainer : root.innerStrong
                      border.width: on ? 1.5 : 1
                      border.color: on ? Colours.m3primary : Qt.alpha(Colours.m3outlineVariant, 0.45)
                      Rectangle {
                        anchors.centerIn: parent
                        width: Tk.px(swatch.on ? 16 : 18)
                        height: width
                        radius: width / 2
                        color: root.roleColour(swatch.modelData.value)
                        border.width: 1
                        border.color: Qt.alpha(Colours.m3outline, 0.35)
                      }
                      StateLayer { radius: swatch.radius; onClicked: slot.put(swatch.modelData.value) }
                    }
                  }
                }
              }
            }

            Component {
              id: toggle
              RowLayout {
                Label { Layout.fillWidth: true; text: slot.modelData.label }
                MSwitch { checked: !!slot.now; cLayer: 2; onToggled: v => slot.put(v) }
              }
            }

            Component {
              id: slider
              ColumnLayout {
                id: slide
                readonly property var r: slot.modelData
                spacing: Tk.spacing.small
                enabled: !slot.dim
                RowLayout {
                  Layout.fillWidth: true
                  Head { Layout.fillWidth: true; text: slide.r.label; opacity: slot.dim ? 0.5 : 1 }
                  Pill {
                    visible: slide.r.first !== undefined && Math.abs(Number(slot.now) - slide.r.first) > 0.02
                    implicitHeight: Tk.px(20)
                    text: slide.r.first ? E.show(slide.r.first, slide.r.unit) : ""
                    onClicked: slot.put(slide.r.first)
                  }
                  Label { text: E.show(slot.now, slide.r.unit); opacity: slot.dim ? 0.5 : 1 }
                }
                MSlider {
                  Layout.fillWidth: true
                  Layout.topMargin: Tk.px(4)
                  Layout.bottomMargin: Tk.px(4)
                  implicitHeight: Tk.px(24)
                  value: (Number(slot.now) - slide.r.from) / (slide.r.to - slide.r.from)
                  onMoved: v => slot.put(E.snap(slide.r.from + v * (slide.r.to - slide.r.from), slide.r.from, slide.r.to, slide.r.step))
                }
              }
            }

            Component {
              id: stepper
              RowLayout {
                id: step
                readonly property var r: slot.modelData
                readonly property real v: Number(slot.now)
                readonly property bool isScale: r.id === "scale"
                function by(d) { slot.put(Math.max(r.from, Math.min(r.to, v + d))) }
                spacing: Tk.spacing.extraSmall
                Label { Layout.fillWidth: true; text: step.r.label; color: Colours.m3onSurfaceVariant }
                IconButton { type: "tonal"; icon: "remove"; iconSize: Tk.iconSize.small; disabled: step.v <= step.r.from; onClicked: step.by(-step.r.step) }
                Pill {
                  Layout.preferredWidth: Math.max(Tk.px(54), implicitWidth)
                  implicitHeight: Tk.px(28)
                  accent: true
                  on: step.isScale && step.v !== step.r.first
                  // 1.15x, 1.5x, 1.0x.
                  text: step.isScale ? (step.v / 100).toFixed(2).replace(/0$/, "") + "\u00d7" : Math.round(step.v)
                  onClicked: slot.put(step.r.first)
                }
                IconButton { type: "tonal"; icon: "add"; iconSize: Tk.iconSize.small; disabled: step.v >= step.r.to; onClicked: step.by(step.r.step) }
              }
            }

            Component {
              id: position
              RowLayout {
                spacing: Tk.spacing.small
                Rectangle {
                  implicitWidth: Tk.px(90)
                  implicitHeight: Tk.px(64)
                  radius: Tk.rounding.medium
                  color: root.inner
                  border.width: 1
                  border.color: Qt.alpha(Colours.m3outlineVariant, 0.42)
                  Grid {
                    anchors.centerIn: parent
                    columns: 3
                    spacing: Tk.px(4)
                    Repeater {
                      model: E.POSITIONS
                      Rectangle {
                        id: cell
                        required property string modelData
                        readonly property bool on: !root.custom && slot.now === modelData
                        width: Tk.px(24)
                        height: Tk.px(15)
                        radius: Tk.px(5)
                        color: on ? Colours.m3primaryContainer : root.innerStrong
                        border.width: on ? 1 : 0
                        border.color: Colours.m3primary
                        Rectangle { anchors.centerIn: parent; width: Tk.px(cell.on ? 8 : 4); height: width; radius: width / 2; color: cell.on ? Colours.m3primary : Colours.m3outlineVariant }
                        StateLayer { radius: cell.radius; onClicked: { root.resetPositionRequested(); slot.put(cell.modelData) } }
                      }
                    }
                  }
                }
                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: Tk.spacing.extraSmall
                  RowLayout {
                    Layout.fillWidth: true
                    Head { Layout.fillWidth: true; text: slot.modelData.label }
                    MText { text: root.custom ? "Custom" : E.positionLabel(slot.now); font.pointSize: Tk.label.small; color: Colours.m3primary }
                  }
                  RowLayout {
                    Layout.fillWidth: true
                    spacing: Tk.spacing.small
                    Pill { Layout.fillWidth: true; implicitHeight: Tk.px(32); icon: "center_focus_strong"; text: "Center"; onClicked: { root.resetPositionRequested(); slot.put("middle-center") } }
                    Pill { Layout.fillWidth: true; implicitHeight: Tk.px(32); icon: "restart_alt"; text: "Reset"; disabled: !root.custom; onClicked: root.resetPositionRequested() }
                  }
                }
              }
            }

            Component {
              id: file
              Pill {
                readonly property string pick: root.icon === "add_reaction" || slot.modelData.label === "Sticker path" ? "Choose sticker" : "Choose image"
                implicitHeight: Tk.px(36)
                accent: true
                on: true
                icon: "add_photo_alternate"
                text: pick
                onClicked: root.fileWanted(pick)
              }
            }

            Component {
              id: text
              ColumnLayout {
                id: entry
                // Saved a moment after the last key, and before anything that
                // takes the field away.
                property bool dirty: false
                property bool wrong: false
                readonly property string stored: String(slot.now === undefined ? "" : slot.now)
                function flush() {
                  saver.stop()
                  if (!dirty) return
                  dirty = false
                  wrong = root.write(slot.modelData, field.field.text) === false
                }
                function sync() { if (!dirty && !field.field.activeFocus) { field.text = stored; wrong = false } }
                onStoredChanged: sync()
                Component.onCompleted: sync()
                Component.onDestruction: if (root.typingIn === entry) root.typingIn = null
                spacing: Tk.spacing.extraSmall
                Timer { id: saver; interval: 350; onTriggered: entry.flush() }
                OutlinedField {
                  id: field
                  Layout.fillWidth: true
                  placeholderText: slot.modelData.label
                  wrong: entry.wrong
                  horizontalPadding: Tk.padding.medium
                  verticalPadding: Tk.padding.medium
                  onEditingFinished: entry.flush()
                  onAccepted: { entry.flush(); field.field.focus = false }
                  Keys.onEscapePressed: e => { e.accepted = true; entry.flush(); field.field.focus = false }
                  Connections {
                    target: field.field
                    function onTextEdited() { entry.dirty = true; saver.restart() }
                    function onActiveFocusChanged() {
                      if (field.field.activeFocus) { root.typingIn = entry; return }
                      entry.flush()
                      if (root.typingIn === entry) root.typingIn = null
                    }
                  }
                }
              }
            }
          }
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: Tk.spacing.small
          Pill {
            Layout.fillWidth: true
            implicitHeight: Tk.px(34)
            icon: "tune"
            text: root.multi ? "Settings" : "More in Settings"
            onClicked: {
              root.flush()
              const host = root.card ? root.card.host : null, page = root.page
              // Arranging holds the desktop over the windows, Settings' too.
              DeskWidgets.arrange(false)
              if (host) host.drawerRequested("settings", page)
            }
          }
          Pill { visible: root.multi; Layout.preferredWidth: Tk.px(36); implicitHeight: Tk.px(34); icon: "content_copy"; color: Colours.m3secondaryContainer; ink: Colours.m3onSecondaryContainer; onClicked: { root.flush(); root.duplicateRequested() } }
          Pill { visible: root.multi; Layout.preferredWidth: Tk.px(36); implicitHeight: Tk.px(34); icon: "delete"; ink: Colours.m3error; onClicked: root.removeRequested() }
          Pill { Layout.preferredWidth: root.multi ? implicitWidth : Tk.px(96); implicitHeight: Tk.px(34); icon: "visibility_off"; text: "Hide"; color: Colours.m3errorContainer; ink: Colours.m3onErrorContainer; onClicked: { root.flush(); root.hideRequested() } }
        }
      }
    }
  }
}
