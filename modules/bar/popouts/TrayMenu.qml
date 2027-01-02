import QtQuick
import QtQuick.Controls
import Quickshell
import "../../.."

// Caelestia bar/popouts/TrayMenu.qml: a menu's entries grouped into cards at
// each separator, submenus pushed on a stack with a Back button. Kept from
// before: check marks, an empty menu collapsing the popout, and the keyboard
// functions (navHorizontal, navText) PopoutContent calls on the page.
Item {
  id: tm
  property var popouts

  implicitWidth: stack.currentItem ? stack.currentItem.implicitWidth : 0
  implicitHeight: stack.currentItem ? stack.currentItem.implicitHeight : 0

  // Keys (from the bar focus mode, Menu / Shift+F10 on a tray item):
  // Right opens a submenu, Left goes back, a letter jumps to the next
  // entry starting with it.
  function navHorizontal(dx) {
    const entry = popouts.nearest(popouts.cursor, "navLabelText")
    if (dx > 0 && entry && entry.modelData.hasChildren) { popouts.cursor.navActivate(); return true }
    if (dx < 0 && stack.depth > 1) { stack.pop(); return true }
    return false
  }
  function navText(t) {
    const ts = popouts.navTargets()
    const from = Math.max(0, ts.indexOf(popouts.cursor))
    const want = t.toLowerCase()
    for (let k = 1; k <= ts.length; k++) {
      const i = (from + k) % ts.length
      const entry = popouts.nearest(ts[i], "navLabelText")
      if (entry && entry.navLabelText().toLowerCase().startsWith(want)) { popouts.cursorIndex = i; popouts.setCursor(ts[i]); return }
    }
  }

  StackView {
    id: stack
    anchors.fill: parent
    // A new page: the cursor starts again on its first entry.
    onDepthChanged: tm.popouts.resetCursor()
    initialItem: menuPage.createObject(null, { handle: tm.popouts.trayItem ? tm.popouts.trayItem.menu : null })
    pushEnter: null; pushExit: null; popEnter: null; popExit: null
    replaceEnter: null; replaceExit: null

    // Hovering another tray icon keeps the page loaded (the name stays
    // "traymenu"), and initialItem is read only once: start over on the
    // new item's menu.
    Connections {
      target: tm.popouts
      function onTrayItemChanged() {
        stack.replace(null, menuPage.createObject(null, { handle: tm.popouts.trayItem ? tm.popouts.trayItem.menu : null }))
      }
    }

    Component {
      id: menuPage
      Item {
        id: page
        property var handle
        property bool isSub: false
        readonly property bool hasChildren: opener.children.values.some(e => !e.isSeparator)
        // The entries between separators, one card each. Read from the opener's
        // list, so a menu that gains or loses entries while open regroups.
        readonly property var groups: {
          const out = []
          let cur = []
          for (const e of opener.children.values) {
            if (e.isSeparator) { if (cur.length) out.push(cur); cur = [] }
            else cur.push(e)
          }
          if (cur.length) out.push(cur)
          return out
        }
        property bool shown: false
        readonly property real padding: Tk.padding.small
        readonly property real spacing: Tk.spacing.small
        // A menu with nothing in it collapses the popout, as Caelestia's
        // (its size cancels the popout's padding).
        implicitWidth: hasChildren ? Tk.sizes.trayMenuWidth + Tk.padding.medium * 2 + padding * 2 : -Tk.padding.large * 2
        implicitHeight: hasChildren ? col.implicitHeight : -Tk.padding.large * 2
        // Each page pops in: fade on DefaultEffects, scale 0.8 -> 1.
        opacity: shown ? 1 : 0
        scale: shown ? 1 : 0.8
        Component.onCompleted: shown = true
        StackView.onActivating: shown = true
        StackView.onDeactivating: shown = false
        Behavior on opacity { Anim { type: "effects" } }
        Behavior on scale { Anim {} }
        QsMenuOpener { id: opener; menu: page.handle }

        Column {
          id: col
          padding: page.padding
          spacing: page.spacing
          Repeater {
            model: page.groups
            Rectangle {
              id: card
              required property var modelData
              width: Tk.sizes.trayMenuWidth + Tk.padding.medium * 2
              height: items.implicitHeight + Tk.padding.medium * 2
              radius: Tk.rounding.large
              color: Colours.m3surfaceContainer

              Column {
                id: items
                x: Tk.padding.medium
                y: Tk.padding.medium
                width: Tk.sizes.trayMenuWidth
                spacing: Tk.spacing.small
                Repeater {
                  model: card.modelData
                  Item {
                    id: entry
                    required property var modelData
                    // Menu text without its mnemonic markers (_File, &File).
                    function navLabelText() { return String(modelData.text || "").replace(/[_&]/g, "") }
                    width: Tk.sizes.trayMenuWidth
                    height: label.implicitHeight
                    StateLayer {
                      // The veil overhangs the row (Caelestia's negative margins).
                      anchors.margins: -Tk.padding.extraSmall / 2
                      anchors.leftMargin: -Tk.padding.small
                      anchors.rightMargin: -Tk.padding.small
                      radius: Tk.rounding.full
                      disabled: !entry.modelData.enabled
                      onClicked: {
                        if (entry.modelData.hasChildren) stack.push(menuPage.createObject(null, { handle: entry.modelData, isSub: true }))
                        else { entry.modelData.triggered(); tm.popouts.closeRequested() }
                      }
                    }
                    Image {
                      id: eIcon
                      anchors.left: parent.left
                      anchors.verticalCenter: parent.verticalCenter
                      width: entry.modelData.icon ? label.implicitHeight : 0
                      height: width
                      source: entry.modelData.icon
                      sourceSize.width: Tk.px(48); sourceSize.height: Tk.px(48)
                      asynchronous: true
                    }
                    MText {
                      id: label
                      anchors.left: eIcon.right
                      anchors.leftMargin: eIcon.width ? Tk.spacing.medium : 0
                      anchors.right: chev.visible ? chev.left : parent.right
                      anchors.rightMargin: chev.visible ? Tk.spacing.medium : 0
                      anchors.verticalCenter: parent.verticalCenter
                      text: entry.modelData.text
                      elide: Text.ElideRight
                      color: entry.modelData.enabled ? Colours.m3onSurface : Colours.m3outline
                    }
                    // Caelestia draws only the submenu chevron; a checked entry
                    // also gets its mark here, so the state isn't lost.
                    MIcon {
                      id: chev
                      anchors.right: parent.right
                      anchors.verticalCenter: parent.verticalCenter
                      visible: entry.modelData.hasChildren || entry.modelData.checkState === Qt.Checked
                      text: entry.modelData.hasChildren ? "chevron_right" : "check"
                      color: entry.modelData.enabled ? Colours.m3onSurface : Colours.m3outline
                    }
                  }
                }
              }
            }
          }
          // The fork's "Hide from tray": into bar.tray.hiddenIcons, which
          // Settings › Tray turns back on.
          Rectangle {
            id: hideCard
            visible: !page.isSub && page.hasChildren && !!tm.popouts.trayItem && String(tm.popouts.trayItem.id || "") !== ""
            width: Tk.sizes.trayMenuWidth + Tk.padding.medium * 2
            height: hideEntry.height + Tk.padding.medium * 2
            radius: Tk.rounding.large
            color: Colours.m3surfaceContainer
            Item {
              id: hideEntry
              function navLabelText() { return hideLabel.text }
              readonly property var modelData: ({ hasChildren: false })
              x: Tk.padding.medium
              y: Tk.padding.medium
              width: Tk.sizes.trayMenuWidth
              height: hideLabel.implicitHeight
              StateLayer {
                anchors.margins: -Tk.padding.extraSmall / 2
                anchors.leftMargin: -Tk.padding.small
                anchors.rightMargin: -Tk.padding.small
                radius: Tk.rounding.full
                onClicked: {
                  const id = tm.popouts.trayItem.id, hidden = Array.from(Config.o.bar.tray.hiddenIcons)
                  tm.popouts.closeRequested()
                  if (hidden.indexOf(id) < 0) Config.set("bar.tray.hiddenIcons", hidden.concat([id]))
                }
              }
              MIcon { id: hideIcon; anchors.verticalCenter: parent.verticalCenter; text: "visibility_off"; color: Colours.m3onSurfaceVariant }
              MText {
                id: hideLabel
                anchors.left: hideIcon.right
                anchors.leftMargin: Tk.spacing.medium
                anchors.right: parent.right
                text: "Hide from tray"
                elide: Text.ElideRight
                color: Colours.m3onSurfaceVariant
              }
            }
          }
          // Back, under the entries: a secondary pill that overhangs its
          // text (more on the right), spacing.extraSmall below the last row.
          Item {
            visible: page.isSub
            width: back.implicitWidth
            height: visible ? back.implicitHeight + Tk.spacing.extraSmall : 0
            Item {
              anchors.bottom: parent.bottom
              width: back.implicitWidth
              height: back.implicitHeight
              Rectangle {
                anchors.fill: parent
                anchors.margins: -Tk.padding.extraSmall / 2
                anchors.leftMargin: -Tk.padding.small
                anchors.rightMargin: -Tk.padding.large
                radius: Tk.rounding.full
                color: Colours.m3secondaryContainer
                StateLayer { color: Colours.m3onSecondaryContainer; onClicked: stack.pop() }
              }
              Row {
                id: back
                anchors.verticalCenter: parent.verticalCenter
                MIcon { anchors.verticalCenter: parent.verticalCenter; text: "chevron_left"; color: Colours.m3onSecondaryContainer }
                MText { anchors.verticalCenter: parent.verticalCenter; text: "Back"; color: Colours.m3onSecondaryContainer }
              }
            }
          }
        }
      }
    }
  }
}
