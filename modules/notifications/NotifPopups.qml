import QtQuick
import Quickshell
import "../.."

// The toast stack (Caelestia modules/notifications/Content.qml + Wrapper.qml).
// The desktop drawer supplies its own insets, motion and shadow. On the
// fullscreen overlay each notification is a separate floating card.
Item {
  id: root

  // Toasts stay out of the way of the notification centre, which shows the
  // same notifications in full (Caelestia's Notifs.shouldShowPopup).
  property bool suppressed: false
  property bool framed: false
  property bool mirrored: false
  // itemAtIndex() is still null on countChanged, and in a delegate's own
  // onCompleted (they are incubated): the stack is measured a turn later, or
  // that card counts as nothing and is clipped off the end.
  property int measureRevision: 0
  function remeasure() { measureRevision++ }
  readonly property int count: list.count

  // Caelestia insets the list by padding.large on the open side and by the
  // clamped padding against the frame: 430 - 16 - 6 = 408 at 1x.
  implicitWidth: Tk.sizes.notifsWidth - Tk.padding.large - Math.max(0, Math.min(Tk.padding.large - Tk.frameBorder, Tk.padding.large))
  implicitHeight: {
    const n = list.count
    if (n === 0 || !root.measureRevision) return 0
    let height = (n - 1) * Tk.spacing.medium
    for (let i = 0; i < n; i++) height += (list.itemAtIndex(i)?.nonAnimHeight ?? 0)
    return Math.min(root.maxHeight, height)
  }
  Behavior on implicitHeight { enabled: !root.framed; Anim {} }

  // How tall the column may grow before it starts scrolling under the
  // "+n" indicators. Set by the window; the screen height by default.
  property real maxHeight: 0

  // Scrollable, as Caelestia's StyledListView: the wheel moves the stack and
  // the "+n" indicators count down. Cards keep their drags (preventStealing).
  MListView {
    id: list

    anchors.fill: parent
    clip: true
    orientation: Qt.Vertical
    spacing: 0
    cacheBuffer: root.maxHeight

    model: ScriptModel {
      values: root.suppressed ? [] : NotifService.visiblePopups
    }

    delegate: NotifWrapper {}

    move: Transition { Anim { property: "y" } }
    displaced: Transition { Anim { property: "y" } }

    ExtraIndicator {
      anchors.top: parent.top
      extra: {
        const n = list.count
        if (n === 0) return 0
        const scrollY = list.contentY
        let height = 0
        for (let i = 0; i < n; i++) {
          height += (list.itemAtIndex(i)?.nonAnimHeight ?? 0) + Tk.spacing.medium
          if (height - Tk.spacing.medium >= scrollY) return i
        }
        return n
      }
    }

    ExtraIndicator {
      anchors.bottom: parent.bottom
      extra: {
        const n = list.count
        if (n === 0) return 0
        const scrollY = list.contentHeight - (list.contentY + list.height)
        let height = 0
        for (let i = n - 1; i >= 0; i--) {
          height += (list.itemAtIndex(i)?.nonAnimHeight ?? 0) + Tk.spacing.medium
          if (height - Tk.spacing.medium >= scrollY) return n - i - 1
        }
        return 0
      }
    }
  }

  // Caelestia's NotifWrapper: carries the gap above the toast (so the first
  // one sits flush), and throws the card off screen as it is removed.
  component NotifWrapper: Item {
    id: wrapper

    required property var modelData
    required property int index
    readonly property real nonAnimHeight: notif.nonAnimHeight
    property int idx

    onIndexChanged: if (index !== -1) idx = index
    Component.onCompleted: Qt.callLater(root.remeasure)

    implicitWidth: root.width
    implicitHeight: notif.implicitHeight + (idx === 0 ? 0 : Tk.spacing.medium)

    ListView.onRemove: removeAnim.start()

    SequentialAnimation {
      id: removeAnim

      PropertyAction { target: wrapper; property: "ListView.delayRemove"; value: true }
      PropertyAction { target: wrapper; property: "enabled"; value: false }
      PropertyAction { target: wrapper; property: "implicitHeight"; value: 0 }
      PropertyAction { target: wrapper; property: "z"; value: 1 }
      Anim {
        target: notif
        property: "x"
        to: (notif.x === 0 ? (root.mirrored ? -1 : 1) : Math.sign(notif.x)) * root.width * 2
        type: "emphasized"
      }
      PropertyAction { target: wrapper; property: "ListView.delayRemove"; value: false }
    }

    Item {
      anchors.top: parent.top
      anchors.topMargin: wrapper.idx === 0 ? 0 : Tk.spacing.medium
      implicitWidth: notif.implicitWidth
      implicitHeight: notif.implicitHeight

      // Only a floating card casts its own shadow. Follow the moving card
      // during a swipe, outside the slot's clipper.
      Elevation {
        visible: !root.framed
        x: notif.x
        y: notif.y
        width: notif.width
        height: notif.height
        radius: notif.radius
        level: 2
        z: -1
      }

      // Clipped to the toast's own slot, so a card being dragged away slides
      // out of view instead of over its neighbours (Caelestia's
      // ClippingRectangle), and an expanding body never spills past it.
      Item {
        anchors.fill: parent
        clip: true

        NotifToast {
          id: notif

          mirrored: root.mirrored
          modelData: wrapper.modelData
          implicitWidth: root.width

          onDismissed: NotifService.dismissPopup(wrapper.modelData)
          onClicked: NotifService.invokePopup(wrapper.modelData)
        }
      }
    }
  }

  // Caelestia components/widgets/ExtraIndicator: "+n" for the toasts that
  // scrolled off the top or bottom of a stack taller than the screen.
  component ExtraIndicator: Rectangle {
    id: indicator

    required property int extra

    anchors.right: parent.right
    anchors.margins: Tk.padding.medium

    color: Colours.m3tertiary
    radius: Tk.rounding.medium
    implicitWidth: count.implicitWidth + Tk.padding.medium * 2
    implicitHeight: count.implicitHeight + Tk.padding.small
    z: 2

    opacity: extra > 0 ? 1 : 0
    scale: extra > 0 ? 1 : 0.5
    visible: opacity > 0

    Elevation {
      anchors.fill: parent
      radius: parent.radius
      opacity: parent.opacity
      z: -1
      level: 2
    }

    MText {
      id: count
      anchors.centerIn: parent
      animate: indicator.opacity > 0
      text: `+${indicator.extra}`
      color: Colours.m3onTertiary
    }

    Behavior on opacity { Anim { type: "effects"; duration: Tk.durations.fastSpatial } }
    Behavior on scale { Anim { type: "fastSpatial" } }
  }
}
