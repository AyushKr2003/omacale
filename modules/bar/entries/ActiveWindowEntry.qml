import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import "../../.."
import "../../../core/TitleMath.js" as TitleMath

// The active window (Caelestia bar/components/ActiveWindow.qml). The entry is
// the free space of its section; the icon and title are centred in it. With
// islands in sections or widgets mode (bar.titleSized) it is instead as long as
// its icon and title need, up to the room there is (bar.titleRoom), and its
// section is sized to it like any other.
Item {
  id: entry
  required property var bar
  Component.onCompleted: bar.registerEntry(entry)
  Component.onDestruction: bar.unregisterEntry(entry)
  property string entryId: "activeWindow"
  // Switched off, it takes no room at all, and the center section is centred.
  readonly property bool shown: bar.cfg.activeWindow.enabled
  property alias win: activeWin
  readonly property bool sized: bar.titleSized
  Layout.fillWidth: !sized
  Layout.fillHeight: !sized
  Layout.alignment: sized ? bar.crossAlign : 0
  // Sized to its content: the length along the bar follows the (animated) title; across, the item.
  // Clear of the island's round ends, at both ends of the title.
  readonly property real endPad: sized ? Tk.padding.small : 0
  implicitWidth: sized ? activeWin.width + (bar.vertical ? 0 : endPad * 2) : 0
  implicitHeight: sized ? activeWin.height + (bar.vertical ? endPad * 2 : 0) : 0
  clip: true

  Item {
    id: activeWin
    visible: bar.cfg.activeWindow.enabled
    readonly property var tl: Sys.activeToplevel
    readonly property string title: {
      const t = tl && tl.title ? tl.title : "Desktop"
      if (!bar.cfg.activeWindow.compact) return t
      const parts = t.split(/\s+[\-\u2013\u2014]\s+/)
      return parts.length > 1 ? parts[parts.length - 1].trim() : t
    }
    // The room the title has beside the icon, along the bar. Caelestia's
    // elideWidth comes out three medium gaps short of the space between
    // its neighbours (the spacers' gaps), and elides that much earlier.
    // Sized to its content, the room is the bar's (never this item's own size,
    // which follows the title), and the title may take all of it.
    readonly property real maxLen: entry.sized
      ? bar.titleRoom - entry.endPad * 2 - (bar.vertical ? winIcon.height : winIcon.width) - Tk.spacing.small
      : (bar.vertical ? parent.height - winIcon.height : parent.width - winIcon.width) - 3 * Tk.spacing.medium
    // The title's length along the bar: from the un-elided text when sized (a measurement that does not
    // depend on the room), else Caelestia's elided one.
    readonly property real titleLen: entry.sized ? Math.max(0, Math.min(Math.ceil(natural.width), maxLen)) : Math.min(metrics.width, maxLen)

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.verticalCenter: parent.verticalCenter
    // A column turns the title a quarter and stacks it under the icon; a
    // row leaves it upright beside the icon.
    width: bar.vertical ? Math.max(winIcon.implicitWidth, metrics.height)
      : winIcon.implicitWidth + Tk.spacing.small + titleLen
    height: bar.vertical ? winIcon.implicitHeight + Tk.spacing.small + titleLen
      : Math.max(winIcon.implicitHeight, metrics.height)
    Behavior on height { enabled: bar.vertical; Anim {} }
    Behavior on width { enabled: !bar.vertical; Anim {} }

    MIcon {
      id: winIcon
      // Centred across the bar (by x/y: see Workspaces `list`).
      x: bar.vertical ? Math.round((parent.width - width) / 2) : 0
      y: bar.vertical ? 0 : Math.round((parent.height - height) / 2)
      animate: true
      text: Sys.appIcon(activeWin.tl && activeWin.tl.wayland ? activeWin.tl.wayland.appId : "", "desktop_windows")
      color: Colours.m3primary
    }
    // Caelestia ActiveWindow: two titles cross-fade when the text changes.
    // A minor change (<= 2 edits on the full title: counter, spinner) swaps
    // in place instead of cross-fading (the fork's ActiveWindow.qml).
    property Item current: title1
    property bool animateTitleChange: true
    property string lastTitle: ""
    // A step above Caelestia's body.small, which read small beside the
    // status icons. Measured with the drawn title's own font: its variable
    // axes make it wider than the family's default.
    readonly property int titleSize: Tk.font(13)
    TextMetrics {
      id: natural
      text: activeWin.title
      font: title1.font
    }
    TextMetrics {
      id: metrics
      text: activeWin.title
      font: title1.font
      elide: Qt.ElideRight
      elideWidth: Math.max(0, activeWin.maxLen)
      // Cross-fade only when the full title changes by more than 2 edits;
      // a smaller edit or a change in elideWidth updates in place.
      onTextChanged: {
        if (!title1 || !title2) return
        const animate = TitleMath.levenshteinGreaterThan(activeWin.lastTitle, text, 2)
        activeWin.animateTitleChange = animate
        activeWin.lastTitle = text
        if (!animate) {
          activeWin.current.text = elidedText
          return
        }
        const next = activeWin.current === title1 ? title2 : title1
        next.text = elidedText
        activeWin.current = next
      }
      onElideWidthChanged: if (activeWin.current) activeWin.current.text = elidedText
    }
    component Title: MText {
      id: t
      // Under the icon on a column, beside it on a row.
      x: bar.vertical ? winIcon.x + Math.round((winIcon.width - width) / 2) : winIcon.x + winIcon.width + Tk.spacing.small
      y: bar.vertical ? winIcon.y + winIcon.height + Tk.spacing.small : winIcon.y + Math.round((winIcon.height - height) / 2)
      width: bar.vertical ? implicitHeight : implicitWidth
      height: bar.vertical ? implicitWidth : implicitHeight
      font.pointSize: activeWin.titleSize
      font.letterSpacing: 1.4
      color: Colours.m3primary
      opacity: activeWin.current === t ? 1 : 0
      Behavior on opacity { enabled: activeWin.animateTitleChange; Anim { type: "effects" } }
      transform: Rotation { angle: bar.vertical ? 90 : 0; origin.x: t.implicitHeight / 2; origin.y: t.implicitHeight / 2 }
    }
    Title {
      id: title1
      Component.onCompleted: {
        text = metrics.elidedText
        activeWin.lastTitle = metrics.text
      }
    }
    Title { id: title2 }
  }

  function navStops() {
    return activeWin.visible && Sys.activeToplevel ? [{ item: activeWin, act: () => bar.scope.openPopoutKeys("activewindow") }] : []
  }
  function popoutAt(a) {
    const w = bar.pointAlong(bar.pointOn(activeWin, a))
    if (bar.cfg.popouts.activeWindow && activeWin.visible && w >= 0 && w <= bar.alen(activeWin) && Sys.activeToplevel)
      return { name: "activewindow", center: bar.centreOf(activeWin) }
    return null
  }
  function popoutCenterFor(name) {
    return name === "activewindow" && activeWin.visible ? bar.centreOf(activeWin) : undefined
  }
}
