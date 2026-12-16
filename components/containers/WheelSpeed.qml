import QtQuick
import "../.."

// Settings › Motion › Scroll speed (appearance.scrollSpeed) for Omacale's own
// scroll views (MFlickable, MListView and the Fade* ones built on them). Qt
// has no property for it: a Flickable scrolls a wheel notch by
// wheelScrollLines × 24 px and a touchpad by the pixels it reports, and
// Hyprland's touchpad scroll_factor (Omarchy's 0.4) is the only scale on
// those. So at any other speed this handler takes the vertical wheel events
// and scrolls the view itself; at 1 it is off, and Qt's (Caelestia's)
// scrolling is untouched.
//
// A pointer handler on the view itself, not an item: a Flickable takes the
// wheel before any MouseArea in or under its content sees it, but its own
// handlers run before its wheelEvent. A nested view in the content still gets
// the wheel first, and an event this can't use (the view is already at that
// end) is passed on.
WheelHandler {
  id: root

  required property Flickable view
  readonly property real speed: Config.o.appearance.scrollSpeed
  readonly property bool vertical: view.flickableDirection === Flickable.VerticalFlick
    || view.flickableDirection === Flickable.HorizontalAndVerticalFlick
    || (view.flickableDirection === Flickable.AutoFlickDirection && view.contentHeight !== view.height)

  parent: view
  target: null
  acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
  enabled: speed > 0 && speed !== 1 && vertical && view.interactive

  onWheel: function(e) {
    const v = root.view
    // Qt's own test: pixels from a touchpad mid-gesture, else wheel notches.
    const touchpad = e.pixelDelta.y !== 0 && e.phase !== Qt.NoScrollPhase
    const dy = touchpad ? e.pixelDelta.y : e.angleDelta.y / 120 * (Qt.styleHints.wheelScrollLines || 3) * 24
    const top = v.originY - v.topMargin
    const bottom = Math.max(top, v.originY + v.contentHeight + v.bottomMargin - v.height)
    const from = !touchpad && root.glide.running ? root.glide.to : v.contentY
    const to = Math.max(top, Math.min(bottom, from - dy * root.speed))
    if (dy === 0 || to === from) {
      e.accepted = false
      return
    }
    v.cancelFlick()
    if (touchpad) {
      // Follow the fingers, as Qt does.
      root.glide.stop()
      v.contentY = to
    } else {
      // Glide to the notch's place, as Qt's own wheel scroll does; notches
      // arriving mid-glide add to where it is heading.
      root.glide.to = to
      root.glide.restart()
    }
  }

  // A property: a pointer handler has no default property for children.
  property Anim glide: Anim {
    target: root.view
    property: "contentY"
    type: "standardSmall"
  }
}
