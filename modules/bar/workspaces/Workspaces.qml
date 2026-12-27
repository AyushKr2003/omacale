import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import "../../.."

// Caelestia workspaces: a pill of M3 shapes (dot = empty, square = occupied,
// a random expressive shape = focused) with each workspace's windows listed
// underneath as app-category icons, and a primary "active" pill that slides
// between workspaces with a trailing edge.
//
// While a special workspace (Omarchy's scratchpad, Super+S) is open, the
// normal list shrinks, fades and blurs behind a scrolling list of the special
// workspaces (modules/bar/components/workspaces/Workspaces.qml, `specialWs`).
Rectangle {
  id: root

  required property var screen
  // A column on a left or right bar, a row on a top or bottom one; everything
  // measured "along" the bar is a height in the first and a width in the second.
  property bool vertical: true
  // Looked up again whenever Hyprland's monitors change. Quickshell deletes a
  // removed monitor's object and makes a new one when it comes back (a
  // DisplayPort screen dropping on wake), and monitorFor() notifies nothing,
  // so bound to it alone this stayed null: the bar's workspaces showed 1
  // until the shell restarted.
  readonly property var monitor: { Hyprland.monitors.values; return Hyprland.monitorFor(screen) }
  readonly property var cfg: Config.o.bar.workspaces
  readonly property int shown: Math.max(1, cfg.shown)
  readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
  readonly property int groupOffset: Math.floor((activeId - 1) / shown) * shown
  readonly property var focusedShapes: ["slanted", "oval", "pill", "triangle", "arrow", "diamond", "pentagon", "gem",
    "verySunny", "sunny", "cookie4", "cookie6", "cookie7", "cookie9", "cookie12", "clover4", "clover8", "softBurst", "ghostish", "arch"]

  // bar.workspaces.focusedShape "layout": the focused cell shows the
  // workspace's Omarchy layout in the glyphs of Omarchy's own workspaces
  // widget -- a circle scrolls, a square tiles, a triangle floats -- and morphs
  // when Super+L cycles it. "random" is Caelestia's random shape.
  readonly property bool layoutShape: cfg.display === "shapes" && cfg.focusedShape === "layout"
  readonly property bool snowShape: cfg.display === "shapes" && cfg.focusedShape === "random" && Preset.barSnow
  onSnowShapeChanged: {
    for (let i = 0; i < rep.count; i++) {
      const it = rep.itemAt(i)
      if (it) it.pickShape()
    }
  }
  // ...and the click on it that cycles the layout (bar.workspaces.layoutClick:
  // "right", "left" or "off"); the other one toggles the scratchpad.
  readonly property int layoutButton: !layoutShape ? Qt.NoButton
    : cfg.layoutClick === "left" ? Qt.LeftButton : cfg.layoutClick === "right" ? Qt.RightButton : Qt.NoButton
  readonly property string activeMode: layoutShape ? LayoutModes.modeOf(activeId) : ""
  function shapeForMode(mode) {
    if (!mode) return ""
    return mode === "scrolling" ? "circle" : mode === "floating" ? "triangle" : "square"
  }

  readonly property var special: monitor && monitor.lastIpcObject ? monitor.lastIpcObject.specialWorkspace : null
  readonly property string specialName: special && special.name ? special.name : ""
  readonly property bool inSpecial: specialName !== ""
  property real blur: inSpecial ? 1 : 0
  Behavior on blur { Anim { type: "standardSmall" } }

  // `rep.itemAt()` is not a binding dependency, and `rep.count` is already the
  // model size while the delegates are still being built: at login a binding
  // that reaches for a delegate resolves to null and, with nothing to depend
  // on, never runs again -- the active pill stayed invisible until switching
  // workspace changed activeId. Delegates bump this on completion so anything
  // resolving one re-evaluates once it exists.
  property int listGen: 0

  // Set by the bar when a short screen has no room for the window icons: the
  // clock, status icons and power must stay on screen, the icons can go.
  property bool iconsFit: true
  // Worked out from the workspaces, not measured, so both are the same
  // whether or not the icons are shown and the bar can decide on them.
  //
  // The fork's Workspace.qml: the shape cell, and under it the windows' icons,
  // flush, pulled up by a tenth of the bar's width, plus padding.extraSmall.
  readonly property bool windowsOn: cfg.showWindows && cfg.maxWindowIcons > 0
  readonly property real cellLen: Tk.barInner - Tk.padding.small
  readonly property real gap: Tk.spacing.small
  readonly property real tuck: Math.round(Tk.barInner / 10)
  readonly property real iconLen: vertical ? iconRef.implicitHeight : iconRef.implicitWidth
  function iconCount(id) {
    const o = wsObject(id)
    return Math.min(o && o.toplevels ? o.toplevels.values.length : 0, cfg.maxWindowIcons)
  }
  // A cell's settled length along the bar, and where it settles: what the
  // active pill heads for (Caelestia's LazyListView preferredHeight/layoutY),
  // never the animating geometry.
  function lenFor(id) {
    const n = windowsOn && iconsFit ? iconCount(id) : 0
    return cellLen + (n > 0 ? n * iconLen - tuck + Tk.padding.extraSmall : 0)
  }
  function posFor(index) {
    let p = 0
    for (let i = 0; i < index; i++) p += lenFor(groupOffset + i + 1) + gap
    return p
  }
  readonly property real bareSize: shown * cellLen + (shown - 1) * gap + Tk.padding.extraSmall * 2
  readonly property real iconsSize: {
    if (!windowsOn) return 0
    let h = 0
    for (let i = 0; i < shown; i++) {
      const n = iconCount(groupOffset + i + 1)
      if (n > 0) h += n * iconLen - tuck + Tk.padding.extraSmall
    }
    return h
  }
  MIcon {
    id: iconRef
    visible: false
    text: "terminal"
  }

  implicitWidth: vertical ? Tk.barInner : list.implicitWidth + Tk.padding.extraSmall * 2
  implicitHeight: vertical ? list.implicitHeight + Tk.padding.extraSmall * 2 : Tk.barInner
  radius: (vertical ? width : height) / 2
  color: Colours.m3surfaceContainer
  Behavior on implicitHeight { enabled: root.vertical; Anim {} }
  Behavior on implicitWidth { enabled: !root.vertical; Anim {} }

  // The workspace cells, in bar order, for the bar focus mode's cursor.
  function navItems() {
    const out = []
    for (let i = 0; i < rep.count; i++) {
      const it = rep.itemAt(i)
      if (it) out.push(it)
    }
    return out
  }

  function wsObject(id) {
    const v = Hyprland.workspaces.values
    for (let i = 0; i < v.length; i++) if (v[i].id === id) return v[i]
    return null
  }

  // Caelestia's Bar.qml wheel: on a special workspace, scrolling closes it.
  function scroll(dy) {
    if (!Config.o.bar.scroll.workspaces) return
    if (inSpecial) Sys.toggleSpecial(specialName.slice("special:".length))
    else if (dy < 0 || activeId > 1) Sys.workspace(dy > 0 ? "r-1" : "r+1")
  }

  // Caelestia services/Hypr.qml: the monitor's specialWorkspace only lives in
  // lastIpcObject, which Quickshell refreshes on demand.
  Connections {
    target: Hyprland
    function onRawEvent(e) {
      const n = e.name
      if (n.endsWith("v2")) return
      if (["workspace", "moveworkspace", "activespecial", "focusedmon"].indexOf(n) >= 0) {
        Hyprland.refreshWorkspaces()
        Hyprland.refreshMonitors()
      } else if (["openwindow", "closewindow", "movewindow", "windowtitle"].indexOf(n) >= 0) {
        Hyprland.refreshToplevels()
        Hyprland.refreshWorkspaces()
      }
    }
  }
  Component.onCompleted: {
    Hyprland.refreshToplevels()
    Hyprland.refreshMonitors()
  }

  Loader {
    anchors.fill: parent
    active: Preset.barSnow
    sourceComponent: SnowCap {
      radius: root.radius
      vertical: root.vertical
      seed: "workspaces"
      kick: root.activeId
    }
  }
  // Winter: the snowflake's turn.
  Loader {
    id: flakeSpin
    active: root.snowShape
    sourceComponent: SnowSpin {
      step: root.activeId
      shown: root.visible && !root.inSpecial
    }
  }

  Item {
    id: normal
    anchors.fill: parent
    scale: root.inSpecial ? 0.8 : 1
    opacity: root.inSpecial ? 0.5 : 1
    Behavior on scale { Anim {} }
    Behavior on opacity { Anim { type: "effects" } }

    layer.enabled: root.blur > 0
    // No auto padding: Caelestia clips the list to its pill, so the blur
    // mustn't spread past it onto the bar.
    layer.effect: MultiEffect {
      autoPaddingEnabled: false
      blurEnabled: true
      blur: root.blur
      blurMax: 32
    }

    Grid {
      id: list
      // Placed by x/y/width/height rather than anchors: a binding that
      // resolves to `undefined` doesn't reliably clear an anchor, and the bar
      // turns from a column into a row while it runs.
      x: Tk.padding.extraSmall
      y: Tk.padding.extraSmall
      width: root.vertical ? parent.width - Tk.padding.extraSmall * 2 : implicitWidth
      height: root.vertical ? implicitHeight : parent.height - Tk.padding.extraSmall * 2
      columns: root.vertical ? 1 : 1000
      spacing: root.gap

      Repeater {
        id: rep
        model: root.shown

        Item {
          id: ws
          required property int index
          readonly property int wsId: root.groupOffset + index + 1
          readonly property var obj: root.wsObject(wsId)
          readonly property var toplevels: obj && obj.toplevels ? obj.toplevels.values : []
          readonly property bool occupied: toplevels.length > 0
          readonly property bool focused: wsId === root.activeId
          readonly property color fg: focused || occupied || root.cfg.occupiedBg ? Colours.m3onSurface : Colours.layer(Colours.m3outlineVariant, 2)
          readonly property real cell: root.cellLen

          readonly property bool hasWindows: occupied && root.iconsFit && root.windowsOn
          readonly property real targetLen: root.lenFor(wsId)
          readonly property real targetPos: root.posFor(index)
          width: root.vertical ? list.width : targetLen
          height: root.vertical ? targetLen : list.height
          Behavior on height { enabled: root.vertical; Anim {} }
          Behavior on width { enabled: !root.vertical; Anim {} }

          // Empty while the layout isn't shown here, or not read yet.
          readonly property string modeShape: focused && root.layoutShape ? root.shapeForMode(root.activeMode) : ""
          function pickShape() {
            if (focused && root.layoutShape) {
              // Not read yet: keep the shape it has until it is.
              if (modeShape) shape.shape = modeShape
              return
            }
            if (focused && root.snowShape) return   // the snowflake shows instead
            shape.shape = focused ? root.focusedShapes[Math.floor(Math.random() * root.focusedShapes.length)]
                                  : (occupied ? "square" : "circle")
          }
          onFocusedChanged: pickShape()
          onModeShapeChanged: pickShape()
          onOccupiedChanged: if (!focused) pickShape()
          Component.onCompleted: {
            pickShape()
            root.listGen++
          }

          // The shape cell, full size and anchored at the start (AlignTop).
          Item {
            width: root.vertical ? ws.width : ws.cell
            height: root.vertical ? ws.cell : ws.height
            MText {
              anchors.centerIn: parent
              visible: root.cfg.display === "numbers"
              animate: true
              text: ws.wsId
              font.family: Tk.clock
              font.pointSize: Tk.body.small
              color: ws.fg
              Behavior on color { CAnim {} }
            }
            // Winter: the clock's snowflake instead of a random shape.
            Loader {
              anchors.centerIn: parent
              active: root.snowShape
              sourceComponent: MIcon {
                text: "ac_unit"
                color: ws.fg
                opacity: ws.focused ? 1 : 0
                scale: ws.focused ? 1 : 0.4
                rotation: flakeSpin.item ? flakeSpin.item.angle : 0
                // Native text smears when turned.
                renderType: flakeSpin.item && flakeSpin.item.moving ? Text.QtRendering : Text.NativeRendering
                Behavior on opacity { Anim { type: "effects" } }
                Behavior on scale { Anim { type: "fastSpatial" } }
              }
            }
            MShape {
              id: shape
              opacity: ws.focused && root.snowShape ? 0 : 1
              Behavior on opacity { Anim { type: "effects" } }
              visible: root.cfg.display !== "numbers"
              anchors.centerIn: parent
              implicitSize: ws.cell
              color: ws.fg
              scale: ws.focused ? 2 / 3 : 1 / 3
              Behavior on scale { Anim { type: ws.focused ? "fastSpatial" : "effects" } }
              Behavior on color { CAnim {} }
            }
          }
          Grid {
            x: root.vertical ? 0 : ws.cell - root.tuck
            y: root.vertical ? ws.cell - root.tuck : 0
            width: root.vertical ? ws.width : implicitWidth
            height: root.vertical ? implicitHeight : ws.height
            columns: root.vertical ? 1 : 1000
            spacing: 0
            Repeater {
              // A ScriptModel keeps the delegates of windows that stay, so a
              // window opening elsewhere doesn't blink every icon.
              model: ScriptModel { values: ws.hasWindows ? ws.toplevels.slice(0, root.cfg.maxWindowIcons) : [] }
              MIcon {
                required property var modelData
                width: root.vertical ? parent.width : implicitWidth
                height: root.vertical ? implicitHeight : parent.height
                grade: 0
                text: Sys.appIcon(modelData.wayland ? modelData.wayland.appId : (modelData.lastIpcObject || {}).class, "terminal")
                color: Colours.m3onSurfaceVariant
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { Anim { type: "effects" } }
              }
            }
          }
        }
      }
    }

    // Runs of consecutive occupied workspaces get a shared background pill.
    Repeater {
      model: {
        if (!root.cfg.occupiedBg) return []
        root.listGen  // re-run once the delegates exist
        const runs = []
        let start = -1
        for (let i = 0; i <= root.shown; i++) {
          const it = i < root.shown ? rep.itemAt(i) : null
          const occ = it && it.occupied
          if (occ && start < 0) start = i
          if (!occ && start >= 0) { runs.push([start, i - 1]); start = -1 }
        }
        return runs
      }
      Rectangle {
        required property var modelData
        readonly property var a: rep.itemAt(modelData[0])
        readonly property var b: rep.itemAt(modelData[1])
        // Caelestia OccupiedBg: the layered highest container, 1px proud of
        // the cells on every side.
        x: (root.vertical ? list.x : a ? list.x + a.x : 0) - 1
        y: (root.vertical ? (a ? list.y + a.y : 0) : list.y) - 1
        width: (root.vertical ? list.width : a && b ? b.x + b.width - a.x : 0) + 2
        height: (root.vertical ? (a && b ? b.y + b.height - a.y : 0) : list.height) + 2
        radius: Math.min(width, height) / 2
        color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)
        z: -1
      }
    }

    ActiveIndicator {
      visible: root.cfg.activeIndicator
      vertical: root.vertical
      list: list
      target: {
        root.listGen  // re-run once the delegates exist
        return rep.count ? rep.itemAt(Math.max(0, Math.min(root.shown - 1, root.activeId - 1 - root.groupOffset))) : null
      }
    }

    // Caelestia: clicking the focused workspace toggles the default special
    // workspace, which on Omarchy is the scratchpad. With the layout shape on,
    // one click on it (layoutButton, right or left) can cycle the layout, as
    // Omarchy's own widget does on a left click of its glyph, and the other
    // click is the scratchpad's. A left click elsewhere switches workspace.
    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      acceptedButtons: root.layoutButton !== Qt.NoButton ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
      onClicked: function(e) {
        const p = mapToItem(list, e.x, e.y)
        const it = list.childAt(p.x, p.y)
        if (!it || it.wsId === undefined) return
        if (it.wsId !== root.activeId) {
          if (e.button === Qt.LeftButton) Sys.workspace(it.wsId)
        } else if (e.button === root.layoutButton) {
          if (!root.inSpecial) LayoutModes.cycle(root.monitor)
        } else Sys.toggleSpecial("scratchpad")
      }
      onWheel: function(e) { root.scroll(e.angleDelta.y) }
    }
  }

  Loader {
    anchors.fill: parent
    opacity: root.inSpecial ? 1 : 0
    active: opacity > 0
    Behavior on opacity { Anim { type: "effects" } }

    sourceComponent: Item {
      Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) / 2
        color: Qt.alpha(Colours.m3scrim, Colours.light ? 0 : 0.2)
      }

      SpecialWorkspaces {
        anchors.fill: parent
        anchors.margins: Tk.padding.extraSmall
        vertical: root.vertical
        monitor: root.monitor
        focusedShapes: root.focusedShapes
        onWheel: dy => root.scroll(dy)

        scale: 0.5
        Component.onCompleted: scale = Qt.binding(() => root.inSpecial ? 1 : 0.5)
        Behavior on scale { Anim {} }
      }
    }
  }
}
