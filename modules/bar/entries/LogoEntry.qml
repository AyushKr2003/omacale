import QtQuick
import QtQuick.Layouts
import "../../.."

// The logo (Caelestia bar/components/OsIcon.qml): left click opens the
// launcher, right click Settings. Full-width row so the icon is centred with
// a rounded x: the bar is an even width and the slot odd, so AlignHCenter
// would put it on a half pixel and blur it. The fork's own mark, the
// crescent, is drawn larger than its slot; every other logo fills it.
Item {
  id: entry
  required property var bar
  Component.onCompleted: bar.registerEntry(entry)
  Component.onDestruction: bar.unregisterEntry(entry)
  property string entryId: "logo"
  readonly property bool shown: bar.cfg.logo
  visible: shown
  Layout.fillWidth: bar.vertical
  Layout.fillHeight: !bar.vertical
  readonly property int slot: Math.round(Tk.body.large * 1.2)
  implicitWidth: bar.vertical ? 0 : Tk.barInner
  implicitHeight: bar.vertical ? slot : 0
  LogoIcon {
    id: logo
    x: Math.round((parent.width - width) / 2)
    y: Math.round(((bar.vertical ? entry.slot : parent.height) - height) / 2)
    width: bar.cfg.logoIcon === "crescent" ? Math.round(Tk.body.large * 1.65) : entry.slot
    height: width
    value: bar.cfg.logoIcon
    size: width
    colour: Colours.m3tertiary
    scale: area.pressed ? 0.9 : entry.hovered ? 1.12 : 1
    Behavior on scale { Anim { type: "fastSpatial" } }
    Loader {
      active: Preset.barSnow
      sourceComponent: WinterHat {
        width: Math.round(logo.width * 0.62)
        height: Math.round(width * 0.85)
        x: Math.round(logo.width * 0.46)
        y: Math.max(-(bar.vertical ? bar.vPadding : 0) - logo.y + 1, -Math.round(height * 0.42))
        rotation: 20
        hovered: entry.hovered
        pressed: area.pressed
        workspace: bar.wsE ? bar.wsE.activeId : 0
      }
    }
  }
  MouseArea {
    id: area
    anchors.fill: logo
    anchors.margins: -Tk.px(4)
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: e => bar.host.toggle(e.button === Qt.RightButton ? "settings" : "launcher")
  }

  // Through hoverAt, not containsMouse: Qt never sees the pointer leave the
  // bar, and the logo would stay grown (BarContent.pointerWatched polls it).
  property bool hovered: false
  function hoverAt(a, onBar) {
    const p = shown ? bar.pointAlong(bar.pointOn(logo, a)) : -1
    hovered = onBar && p >= -Tk.px(4) && p <= bar.alen(logo) + Tk.px(4)
  }

  function navStops() {
    return [{ item: logo, act: () => bar.leaveFor("launcher") }]
  }
}
