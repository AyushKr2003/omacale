import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/WidgetGrid.js" as G

// The options of the widget picked while arranging (the fork's
// WidgetQuickPopover.qml), beside its card.
Rectangle {
  id: root
  property Item card
  property var area
  readonly property string cardType: card ? card.type : ""
  readonly property var meta: cardType ? G.TYPES[cardType] : null
  readonly property var opts: card && card.entry && card.entry.options ? card.entry.options : ({})
  readonly property bool isFree: !!meta && !!meta.free
  readonly property bool isMulti: !!meta && !!meta.multi
  readonly property bool isImage: cardType === "customImage"
  readonly property bool isSticker: cardType === "sticker"
  readonly property bool isText: cardType === "customText"
  readonly property bool showShape: !!card && !!meta && (
    (isImage && (opts.fitMode || "shape") !== "auto") ||
    (isText && opts.backdropMode === "shape") ||
    (!isFree && card.size === "1x1" && !meta.plain)
  )
  readonly property real gap: Tk.spacing.medium
  readonly property bool fitsRight: card ? card.x + card.width + gap + width <= area.right : true

  property string textTargetId: ""
  property string textDraft: ""
  property bool textDirty: false
  readonly property bool typing: textField.field.activeFocus
  readonly property string entryText: isText ? String(opts.content !== undefined ? opts.content : (opts.text || "")) : ""

  function set(p) { if (card) DeskWidgets.patch(card.modelData, p) }
  function flushText() {
    textSaveTimer.stop()
    if (!textDirty || !textTargetId) return
    const id = textTargetId, val = textDraft
    textDirty = false
    DeskWidgets.patch(id, { options: { content: val } })
  }
  function syncText() {
    textTargetId = card ? card.modelData : ""
    const v = isText ? entryText : ""
    textDraft = v
    textField.text = v
    textDirty = false
  }
  onCardChanged: { flushText(); syncText() }
  onEntryTextChanged: if (!typing && !textDirty) { textDraft = entryText; textField.text = entryText }
  Component.onCompleted: syncText()
  Component.onDestruction: flushText()

  Timer { id: textSaveTimer; interval: 350; onTriggered: root.flushText() }

  width: Tk.px(300)
  height: Math.min(Math.max(Tk.px(120), area.bottom - area.top), col.implicitHeight + Tk.padding.large * 2)
  x: card ? G.clamp(fitsRight ? card.x + card.width + gap : card.x - gap - width, area.left, area.right - width) : area.left
  y: card ? G.clamp(card.y, area.top, area.bottom - height) : area.top
  radius: Tk.rounding.extraLarge
  color: Colours.palette.m3surfaceContainer
  border.width: 1
  border.color: Colours.m3outlineVariant
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  component Head: MText { Layout.topMargin: Tk.spacing.small; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }

  MFlickable {
    id: flick
    anchors.fill: parent
    anchors.margins: Tk.padding.large
    clip: true
    contentHeight: col.implicitHeight

    ColumnLayout {
      id: col
      width: flick.width
      spacing: Tk.spacing.small

      RowLayout {
        Layout.fillWidth: true
        spacing: Tk.spacing.extraSmall
        MIcon { text: root.meta ? root.meta.icon : "widgets"; size: Tk.iconSize.medium; fill: 1; color: Colours.m3primary }
        MText { Layout.fillWidth: true; text: root.meta ? root.meta.label : ""; font.pointSize: Tk.title.small; elide: Text.ElideRight }
        IconButton {
          visible: root.isMulti
          type: "text"
          icon: "content_copy"
          iconSize: Tk.iconSize.small
          onClicked: {
            if (!root.card) return
            const base = root.textDirty && root.textTargetId
              ? G.patched(DeskWidgets.entries, root.textTargetId, { options: { content: root.textDraft } })
              : DeskWidgets.entries
            root.textDirty = false
            textSaveTimer.stop()
            DeskWidgets.save(G.duplicated(base, root.card.modelData))
            DeskWidgets.selected = ""
          }
        }
        IconButton {
          visible: root.isMulti
          type: "text"
          icon: "delete"
          iconSize: Tk.iconSize.small
          inactiveOnColour: Colours.m3error
          onClicked: {
            if (!root.card) return
            root.textDirty = false
            textSaveTimer.stop()
            DeskWidgets.remove(root.card.modelData)
          }
        }
        IconButton {
          visible: !root.isMulti
          type: "text"
          icon: "visibility_off"
          iconSize: Tk.iconSize.small
          onClicked: root.set({ enabled: false })
        }
        IconButton {
          type: "text"
          icon: "close"
          iconSize: Tk.iconSize.small
          onClicked: { root.flushText(); DeskWidgets.selected = "" }
        }
      }

      // Image / sticker picker
      IconTextButton {
        visible: root.isImage || root.isSticker
        Layout.fillWidth: true
        icon: "add_photo_alternate"
        text: root.isSticker ? "Choose sticker" : "Choose image"
        type: "tonal"
        isRound: true
        onClicked: if (root.card && root.card.host) root.card.host.pickFile(root.card.modelData, text)
      }
      Head { visible: root.isImage; text: "Fit" }
      Row {
        visible: root.isImage
        spacing: Tk.spacing.small
        Repeater {
          model: [{ v: "shape", t: "Shape" }, { v: "auto", t: "Auto" }]
          FocusChip {
            required property var modelData
            clickable: true
            text: modelData.t
            on: (root.opts.fitMode || "shape") === modelData.v
            onClicked: root.set({ options: { fitMode: modelData.v } })
          }
        }
      }

      // Custom text controls
      OutlinedField {
        id: textField
        visible: root.isText
        Layout.fillWidth: true
        Layout.topMargin: Tk.spacing.extraSmall
        placeholderText: "Text"
        horizontalPadding: Tk.padding.medium
        verticalPadding: Tk.padding.medium
        onEditingFinished: root.flushText()
        onAccepted: { root.flushText(); textField.field.focus = false }
        Keys.onEscapePressed: e => {
          e.accepted = true
          root.flushText()
          textField.field.focus = false
        }
        Connections {
          target: textField.field
          function onTextEdited() {
            root.textDirty = true
            root.textDraft = textField.field.text
            textSaveTimer.restart()
          }
          function onActiveFocusChanged() {
            if (!textField.field.activeFocus) root.flushText()
          }
        }
      }
      Head { visible: root.isText; text: "Backdrop" }
      Flow {
        visible: root.isText
        Layout.fillWidth: true
        spacing: Tk.spacing.small
        Repeater {
          model: [{ v: "none", t: "None" }, { v: "pill", t: "Pill" }, { v: "card", t: "Card" }, { v: "shape", t: "Shape" }]
          FocusChip {
            required property var modelData
            clickable: true
            text: modelData.t
            on: (root.opts.backdropMode || "none") === modelData.v
            onClicked: root.set({ options: { backdropMode: modelData.v } })
          }
        }
      }
      Head { visible: root.isText; text: "Align" }
      Row {
        visible: root.isText
        spacing: Tk.spacing.small
        Repeater {
          model: [{ v: "left", t: "Left" }, { v: "center", t: "Centre" }, { v: "right", t: "Right" }]
          FocusChip {
            required property var modelData
            clickable: true
            text: modelData.t
            on: (root.opts.align || "center") === modelData.v
            onClicked: root.set({ options: { align: modelData.v } })
          }
        }
      }
      Head { visible: root.isText; text: "Colour" }
      Flow {
        visible: root.isText
        Layout.fillWidth: true
        spacing: Tk.spacing.small
        Repeater {
          model: [
            { v: "onSurface", t: "Default" },
            { v: "primary", t: "Primary" },
            { v: "secondary", t: "Secondary" },
            { v: "tertiary", t: "Tertiary" },
            { v: "onSurfaceVariant", t: "Muted" },
            { v: "white", t: "White" }
          ]
          FocusChip {
            required property var modelData
            clickable: true
            text: modelData.t
            on: (root.opts.colorRole || "onSurface") === modelData.v
            onClicked: root.set({ options: { colorRole: modelData.v } })
          }
        }
      }
      RowLayout {
        visible: root.isText
        Layout.fillWidth: true
        Layout.topMargin: Tk.spacing.extraSmall
        MText { Layout.fillWidth: true; text: "Font size"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
        IconButton {
          type: "tonal"
          icon: "remove"
          iconSize: Tk.iconSize.small
          disabled: fontVal.now <= 12
          onClicked: fontVal.step(-4)
        }
        MText {
          id: fontVal
          readonly property int now: G.clamp(Math.round(Number(root.opts.fontSize) || 28), 12, 140)
          function step(d) { root.set({ options: { fontSize: G.clamp(now + d, 12, 140) } }) }
          Layout.preferredWidth: Tk.px(44)
          horizontalAlignment: Text.AlignHCenter
          text: now + "pt"
        }
        IconButton {
          type: "tonal"
          icon: "add"
          iconSize: Tk.iconSize.small
          disabled: fontVal.now >= 140
          onClicked: fontVal.step(4)
        }
      }

      // Cell sizes (hidden for free-size widgets)
      Head { visible: !!root.meta && root.meta.sizes.length > 0; text: "Size" }
      Row {
        visible: !!root.meta && root.meta.sizes.length > 0
        spacing: Tk.spacing.small
        Repeater {
          model: root.meta ? root.meta.sizes : []
          FocusChip {
            required property string modelData
            clickable: true
            // Read as width by height, like everything else on screen.
            text: G.cols(modelData) + " × " + G.rows(modelData)
            on: !!root.card && root.card.size === modelData
            onClicked: root.set({ sizeMode: modelData })
          }
        }
      }

      // Surface style (not applicable to a sticker with no plate)
      Head { visible: !root.isSticker; text: "Style" }
      Row {
        visible: !root.isSticker
        spacing: Tk.spacing.small
        Repeater {
          model: [{ v: "", t: "Default" }, { v: "glass", t: "Glass" }, { v: "blur", t: "Blur" }, { v: "material", t: "Solid" }]
          FocusChip {
            required property var modelData
            clickable: true
            text: modelData.t
            on: !!root.card && (root.card.entry.style || "") === modelData.v
            onClicked: root.set({ style: modelData.v })
          }
        }
      }

      Head { visible: root.showShape; text: "Shape" }
      Flow {
        visible: root.showShape
        Layout.fillWidth: true
        spacing: Tk.spacing.small
        Repeater {
          model: G.SHAPES
          Item {
            id: pick
            required property string modelData
            readonly property bool on: !!root.card && root.card.shape === modelData
            width: Tk.px(28)
            height: width
            MShape { visible: pick.modelData !== "rounded"; anchors.fill: parent; shape: visible ? pick.modelData : "circle"; color: pick.on ? Colours.m3primary : Colours.m3secondaryContainer }
            Rectangle { visible: pick.modelData === "rounded"; anchors.fill: parent; radius: Tk.rounding.small; color: pick.on ? Colours.m3primary : Colours.m3secondaryContainer }
            StateLayer { radius: width / 2; onClicked: root.set({ options: { outerShape: pick.modelData } }) }
          }
        }
      }

      RowLayout {
        visible: !root.isFree
        Layout.fillWidth: true
        Layout.topMargin: Tk.spacing.small
        MText { Layout.fillWidth: true; text: "Scale"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
        IconButton { type: "tonal"; icon: "remove"; iconSize: Tk.iconSize.small; disabled: value.now <= G.MIN_SCALE; onClicked: value.step(-0.1) }
        MText {
          id: value
          readonly property real now: root.card ? G.scaleOf(root.card.entry) : 1
          function step(d) { const v = G.itemScale(now + d); root.set({ options: { scale: v === 1 ? null : v } }) }
          Layout.preferredWidth: Tk.px(44)
          horizontalAlignment: Text.AlignHCenter
          text: Math.round(now * 100) + "%"
        }
        IconButton { type: "tonal"; icon: "add"; iconSize: Tk.iconSize.small; disabled: value.now >= G.MAX_SCALE; onClicked: value.step(0.1) }
      }
    }
  }
}
