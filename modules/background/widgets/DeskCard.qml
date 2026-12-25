import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../../.."
import "../../../core/WidgetGrid.js" as G

// One desktop widget: its plate (the fork's WidgetCardShell/WidgetSurface)
// and, while arranging, dragging and resizing (its WidgetWrapper).
//
// The fork blurs its own wallpaper item behind the plate. Omarchy draws the
// wallpaper in another window, so the blur is Hyprland's (Bar.applyDesktopBlur)
// and its "frosted" style, a shader over those pixels, isn't here.
Item {
  id: root

  required property string modelData
  property var host
  readonly property var cfg: DeskWidgets.cfg
  readonly property var entry: DeskWidgets.byId[modelData] || ({ id: modelData, options: {} })
  readonly property string type: G.typeOf(entry)
  readonly property string size: G.sizeOf(entry)
  readonly property string shape: G.shapeOf(entry)
  readonly property bool shaped: shape !== "rounded"
  readonly property bool pill: !!(G.TYPES[type] && G.TYPES[type].height)
  readonly property bool free: G.isFree(entry)
  readonly property bool isText: type === "customText"
  readonly property bool ownPlate: type === "customImage" || type === "sticker" || type === "customText"
  readonly property bool textPill: isText && !!entry.options && entry.options.backdropMode === "pill"
  readonly property string style: ["glass", "blur", "material"].includes(entry.style) ? entry.style : cfg.surfaceStyle
  readonly property bool material: style === "material"
  readonly property bool locked: !DeskWidgets.editing || DeskWidgets.picking
  readonly property bool selected: DeskWidgets.selected === modelData

  // ------------------------------------------------------------ for the content
  property real liveScale: 0          // while its corner is dragged
  property real liveSize: 0           // while a free widget's corner is dragged (design px)
  property var measured: null         // { w, h, ratio } reported by image/text content (design px)
  readonly property real s: DeskWidgets.scale * (free ? 1 : (liveScale || G.scaleOf(entry)))
  readonly property real pad: px(shaped ? 21 : size === "2x2" ? 16 : 14)
  function px(n) { return Math.round(Tk.px(n) * s) }
  function pt(n) { return Math.max(6, n * s) }
  function tone(c, strong) { return material ? c : Qt.alpha(c, strong ? (Colours.light ? 0.85 : 0.8) : Colours.light ? 0.7 : 0.6) }
  function reportMeasured(m) {
    measured = m
    if (!host) return
    if (m) host.setMeasured(modelData, m)
    else host.clearMeasured(modelData)
  }
  Component.onDestruction: if (host) host.clearMeasured(modelData)
  readonly property color inner: material ? Colours.palette.m3surfaceContainerHigh : Qt.alpha(Colours.palette.m3surfaceContainerHighest, 0.5)
  readonly property color innerStrong: material ? Colours.palette.m3surfaceContainerHighest : Qt.alpha(Colours.palette.m3surfaceContainerHighest, 0.8)
  readonly property color track: Qt.alpha(Colours.m3onSurface, material ? 0.16 : 0.2)

  // ------------------------------------------------------------ place
  readonly property var area: host.area
  readonly property var home: host.places[modelData] || ({ x: area.left, y: area.top })
  property bool dragging: false
  property bool resizing: false
  property real dragX: 0
  property real dragY: 0
  readonly property var box: {
    const m = liveSize > 0 && isText ? Object.assign({}, measured, { w: liveSize }) : measured
    const e = liveSize > 0 ? Object.assign({}, entry, { options: Object.assign({}, entry.options, isText ? { maxWidth: liveSize } : { size: liveSize }) }) : entry
    return { w: G.widthOf(e, m), h: G.heightOf(e, m) }
  }
  width: px(box.w)
  height: px(box.h)
  x: dragging ? dragX : Math.round(G.clamp(home.x, area.left, area.right - width))
  y: dragging ? dragY : Math.round(G.clamp(home.y, area.top, area.bottom - height))
  z: dragging || resizing ? 3 : selected ? 2 : hover.hovered ? 1 : 0
  scale: dragging ? 1.015 : 1
  Behavior on scale { Anim { type: "fastSpatial" } }
  Behavior on x { enabled: root.host.settled && !root.dragging; Anim {} }
  Behavior on y { enabled: root.host.settled && !root.dragging; Anim {} }

  // ------------------------------------------------------------ plate
  Item {
    anchors.fill: parent
    visible: !root.ownPlate
    layer.enabled: !GameMode.enabled
    // Fainter than the alpha Hyprland starts blurring at, or the blur would
    // reach out under the shadow.
    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Colours.m3shadow; shadowOpacity: 0.2; shadowBlur: 0.6; shadowVerticalOffset: 4 }
    readonly property color plate: {
      if (root.material) return Colours.palette.m3surfaceContainer
      const o = root.cfg.opacity
      return Qt.alpha(Colours.palette.m3surface, root.style === "blur" ? G.clamp(o * 0.85, 0.32, 0.85) : root.cfg.blur ? G.clamp(o * 0.56, 0.32, 0.58) : G.clamp(o * 0.68, 0.32, 0.72))
    }
    readonly property color rim: root.material ? Qt.alpha(Colours.m3outlineVariant, 0.44) : Qt.alpha(Qt.tint(Colours.m3outlineVariant, Qt.rgba(1, 1, 1, Colours.light ? 0.35 : 0.24)), 0.58)
    id: plateItem
    Rectangle {
      visible: !root.shaped
      anchors.fill: parent
      radius: root.pill ? height / 2 : Tk.rounding.extraLarge * G.clamp(root.s, 0.8, 1.25)
      color: plateItem.plate
      border.width: 1
      border.color: plateItem.rim
      Rectangle {
        visible: root.style === "glass"
        anchors.fill: parent
        radius: parent.radius
        gradient: Gradient {
          GradientStop { position: 0; color: Qt.rgba(1, 1, 1, Colours.light ? 0.3 : 0.13) }
          GradientStop { position: 0.4; color: Qt.rgba(1, 1, 1, Colours.light ? 0.06 : 0.03) }
          GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.06) }
        }
      }
    }
    MShape {
      visible: root.shaped
      anchors.fill: parent
      shape: root.shaped ? root.shape : "circle"
      color: plateItem.plate
      sheen: root.style === "glass" ? glassSheen : null
      LinearGradient {
        id: glassSheen
        y2: plateItem.height
        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, Colours.light ? 0.3 : 0.15) }
        GradientStop { position: 0.4; color: Qt.rgba(1, 1, 1, Colours.light ? 0.06 : 0.03) }
        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, Colours.light ? 0.02 : 0.07) }
      }
      strokeColor: plateItem.rim
      strokeWidth: 1
    }
  }

  Loader {
    id: contentLoader
    anchors.fill: parent
    source: ({ weather: "WeatherWidget.qml", timers: "TimerWidget.qml", calendar: "CalendarWidget.qml",
      battery: "BatteryWidget.qml", countdown: "CountdownWidget.qml", resources: "ResourcesWidget.qml", media: "MediaWidget.qml",
      todo: "TodoWidget.qml", notes: "NotesWidget.qml", usercard: "UserWidget.qml", atAGlance: "GlanceWidget.qml", weatherPill: "WeatherPillWidget.qml",
      customImage: "ImageWidget.qml", sticker: "StickerWidget.qml", customText: "TextWidget.qml" })[root.type] || ""
    onLoaded: item.card = root
  }
  // Right click: arrange. The buttons under it keep the left one.
  MouseArea {
    anchors.fill: parent
    enabled: root.locked
    acceptedButtons: Qt.RightButton
    onClicked: DeskWidgets.arrange(true)
  }

  // ------------------------------------------------------------ arranging
  HoverHandler { id: hover; enabled: !root.locked }
  readonly property bool marked: !locked && (hover.hovered || dragging || resizing || selected)
  readonly property bool held: dragging || resizing || selected
  Rectangle {
    visible: root.marked && !root.shaped
    anchors.fill: parent
    radius: root.pill ? height / 2 : root.textPill ? Math.min(height / 2, root.px(32)) : Tk.rounding.extraLarge * G.clamp(root.s, 0.8, 1.25)
    color: "transparent"
    border.width: 2
    border.color: Qt.alpha(Colours.m3primary, root.held ? 1 : 0.55)
  }
  MShape {
    visible: root.marked && root.shaped
    anchors.fill: parent
    shape: root.shaped ? root.shape : "circle"
    color: "transparent"
    strokeWidth: 2
    strokeColor: Qt.alpha(Colours.m3primary, root.held ? 1 : 0.55)
  }
  MouseArea {
    id: grip
    property point from
    property point start
    anchors.fill: parent
    visible: !root.locked
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    preventStealing: true
    cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    onPressed: m => { from = mapToItem(root.parent, m.x, m.y); start = Qt.point(root.x, root.y) }
    onPositionChanged: m => {
      if (!(m.buttons & Qt.LeftButton)) return
      const p = mapToItem(root.parent, m.x, m.y), dx = p.x - from.x, dy = p.y - from.y
      if (!root.dragging && Math.hypot(dx, dy) < 4) return
      const to = root.host.magnet(root, start.x + dx, start.y + dy, !(m.modifiers & Qt.ShiftModifier))
      root.dragX = to.x
      root.dragY = to.y
      root.dragging = true
    }
    onReleased: m => {
      if (root.dragging) {
        DeskWidgets.patch(root.modelData, { x: root.dragX, y: root.dragY })
      } else if (m.button === Qt.LeftButton && contentLoader.item && contentLoader.item.needsFile) {
        DeskWidgets.selected = root.modelData
        root.host.pickFile(root.modelData, contentLoader.item.pickTitle || "Choose image")
      } else {
        DeskWidgets.selected = root.selected ? "" : root.modelData
      }
      done()
    }
    onCanceled: done()
    function done() { root.dragging = false; root.host.lines = ({}) }
  }
  Rectangle {
    visible: !root.locked
    opacity: root.marked ? 1 : 0
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.margins: Tk.px(6)
    width: Tk.px(28)
    height: width
    radius: width / 2
    color: root.resizing || corner.containsMouse ? Colours.m3primary : Colours.m3secondaryContainer
    Behavior on opacity { Anim { type: "fastEffects" } }
    MIcon { anchors.centerIn: parent; text: "open_in_full"; color: root.resizing || corner.containsMouse ? Colours.m3onPrimary : Colours.m3onSecondaryContainer }
    MouseArea {
      id: corner
      property real from
      property real base
      anchors.fill: parent
      hoverEnabled: true
      preventStealing: true
      cursorShape: root.isText ? Qt.SizeHorCursor : Qt.SizeFDiagCursor
      onPressed: m => {
        const p = mapToItem(root.parent, m.x, m.y)
        if (root.free) {
          const t = G.TYPES[root.type]
          from = root.isText ? p.x : p.x + p.y
          base = root.isText ? G.clamp(Math.round(root.width / root.host.unit), t.minSize, t.maxSize)
            : G.clampSize(root.type, root.entry.options ? root.entry.options.size : 0)
          root.liveSize = base
        } else {
          from = p.x + p.y
          base = G.scaleOf(root.entry)
          root.liveScale = base
        }
        root.resizing = true
      }
      onPositionChanged: m => {
        if (!root.resizing) return
        const p = mapToItem(root.parent, m.x, m.y)
        if (root.free) {
          const t = G.TYPES[root.type]
          const u = root.host.unit
          // The whole area, not what is right of the card: one against the
          // right edge moves over as it grows.
          const maxW = Math.max(t.minSize, Math.min(t.maxSize, Math.floor((root.area.right - root.area.left) / u)))
          if (root.isText) {
            root.liveSize = Math.round(G.clamp(base + (p.x - from) / u, t.minSize, maxW))
          } else {
            const ratio = root.type === "customImage" && root.entry.options && root.entry.options.fitMode === "auto" && root.measured && root.measured.ratio > 0 ? G.clamp(root.measured.ratio, 0.35, 2.8) : 1
            const maxH = Math.max(t.minSize, Math.floor((root.area.bottom - root.area.top) / u * ratio))
            root.liveSize = Math.round(G.clamp(base + (p.x + p.y - from) / (2 * u), t.minSize, Math.min(maxW, maxH)))
          }
        } else {
          root.liveScale = G.itemScale(base + (p.x + p.y - from) / ((G.span(G.cols(root.size)) + G.heightOf(root.entry)) * root.host.unit))
        }
      }
      onReleased: {
        if (!root.resizing) return
        if (root.free) {
          const patch = {}
          patch[root.isText ? "maxWidth" : "size"] = Math.round(root.liveSize)
          DeskWidgets.patch(root.modelData, { options: patch })
        } else {
          DeskWidgets.patch(root.modelData, { options: { scale: root.liveScale === 1 ? null : root.liveScale } })
        }
        done()
      }
      onCanceled: done()
      function done() { root.resizing = false; root.liveScale = 0; root.liveSize = 0 }
    }
  }
}
