import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/WidgetGrid.js" as G

// "Widget customization" of the fork's DesktopWidgetsPage (WidgetOptionCard):
// a group of rows for each widget that is on. Which rows, and what they read
// and write, is WidgetGrid.js's.
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  spacing: Tk.spacing.extraSmall / 2

  SectionHeader { opacity: DeskWidgets.ids.length ? 1 : 0; row: ({ text: "Widget customization" }) }

  Repeater {
    model: DeskWidgets.ids
    ColumnLayout {
      id: card
      required property string modelData
      readonly property var entry: DeskWidgets.byId[modelData] || ({ id: modelData })
      readonly property var rows: G.optionRows(G.typeOf(entry))
      Layout.fillWidth: true
      Layout.topMargin: Tk.spacing.small
      spacing: Tk.spacing.extraSmall / 2

      MText {
        Layout.fillWidth: true
        Layout.leftMargin: Tk.padding.small
        Layout.bottomMargin: Tk.spacing.extraSmall
        text: G.nameOf(card.entry, DeskWidgets.entries)
        color: Colours.m3primary
        font.pointSize: Tk.label.large
        weight: Font.Medium
        elide: Text.ElideRight
      }
      Repeater {
        model: card.rows
        Loader {
          id: slot
          required property var modelData
          required property int index
          readonly property bool isFirst: index === 0
          readonly property bool isLast: !card.rows.slice(index + 1).some(r => G.optionShown(r, card.entry))
          readonly property var now: G.optionValue(modelData, card.entry)
          property bool wrong: false
          function put(v) {
            const p = G.optionPatch(modelData, v, card.entry)
            wrong = p === null
            if (p) DeskWidgets.patch(card.modelData, p)
          }
          Layout.fillWidth: true
          visible: G.optionShown(modelData, card.entry)
          sourceComponent: ({ select: select, stepper: stepper, text: text, toggle: toggle })[modelData.type]

          Component { id: select; RowSelect { settings: root.settings; row: slot.modelData; first: slot.isFirst; last: slot.isLast; value: String(slot.now); onPicked: v => slot.put(v) } }
          Component { id: stepper; RowStepper { settings: root.settings; row: slot.modelData; first: slot.isFirst; last: slot.isLast; value: Number(slot.now); onEdited: v => slot.put(v) } }
          Component { id: text; RowText { settings: root.settings; row: slot.modelData; first: slot.isFirst; last: slot.isLast; value: String(slot.now); error: slot.wrong ? "Use YYYY-MM-DD" : ""; onEdited: v => slot.put(v) } }
          Component { id: toggle; RowToggle { settings: root.settings; row: slot.modelData; first: slot.isFirst; last: slot.isLast; checked: !!slot.now; onToggled: c => slot.put(c) } }
        }
      }
    }
  }
}
