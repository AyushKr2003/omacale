import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import qs.Commons
import "../.."
import "../../core/BarLayout.js" as BarLayout

// Slot that loads and hosts a single 3rd-party bar widget from the
// barWidgetRegistry, injecting the PluginBarFacade as `bar`.
// Includes a compatibility adapter that repairs positioning and geometry for
// widgets using Omarchy's KeyboardPanel or PopupCard, ensuring the popup opens
// directly next to Omacale's bar, on whichever edge it is, and matches
// Caelestia M3 styling.
//
// Sizing. The widget is laid out in Omarchy's own units (barSize, iconSlot,
// iconCanvas) and scaled by host.pluginIconScale, so its mark is drawn at the
// size of Omacale's status icons whatever the plugin hardcodes. Three shapes:
//   icon    - fits the bar's breadth: one status-icon cell (cellLen), or
//             its own length when it is a longer stack.
//   rotated - a short horizontal label (e.g. "ELIZA ▮") on a column: drawn
//             whole and turned 90°, as Caelestia turns the active window
//             title. On a row (a top or bottom bar) it is a "label" instead,
//             drawn upright.
//   proxy   - too long to read turned: a host icon stands in, and the real
//             item stays underneath as the popup anchor and click target.
Item {
  id: root

  required property var entry
  required property var host
  // A slot in a column (left or right bar) or in a row (top or bottom bar).
  property bool vertical: true
  // The edge of the bar this slot is in (BarContent.edge), per screen.
  property string edge: host ? host.position : "left"
  // One facade per slot, not per plugin id: a widget on each monitor gets its
  // own click targets and popout, and the facade dies with the widget.
  readonly property var bar: facade
  // The size of one status icon (an MIcon at the default size) along the bar,
  // from the pill.
  property real cellLen: Tk.body.small * 2

  readonly property string moduleName: host.entryId(entry)
  readonly property var moduleSettings: host.entrySettings(entry)

  // Resolve only after registration. A populated registry otherwise starts
  // the widget during construction and again when the slot completes.
  property bool registered: false
  readonly property var registryComponent: {
    if (!registered) return null
    var reg = host.barWidgetRegistry
    if (!reg || !reg.widgets) return null
    void(reg.revision)
    var w = reg.widgets
    return w[moduleName] ? w[moduleName].component : null
  }

  property Item activeItem: null
  readonly property var moduleMetadata: {
    var reg = host.barWidgetRegistry
    return reg && typeof reg.metadataFor === "function" ? reg.metadataFor(moduleName) : null
  }
  readonly property string displayName: moduleMetadata && moduleMetadata.displayName
    ? String(moduleMetadata.displayName) : moduleName

  readonly property real iconScale: host.pluginIconScale
  readonly property real logicalBreadth: host.pluginBarSize
  readonly property real logicalCell: cellLen / iconScale
  // Longest label that is still turned (in a column) rather than replaced, in
  // bar widths; on a row a label is drawn upright and can run longer.
  readonly property real maxRotatedSpan: vertical ? 3 : 8

  readonly property real naturalWidth: activeItem ? Math.max(0, Number(activeItem.implicitWidth) || 0) : 0
  readonly property real naturalHeight: activeItem ? Math.max(0, Number(activeItem.implicitHeight) || 0) : 0

  // The widget's own bar button (the first WidgetButton in its tree). Read,
  // never restyled: it says whether the widget has anything to show and how
  // wide its label really is.
  property Item primaryButton: null
  // A text button whose label is wider than the bar, drawn inside a slot that
  // claims to fit (e.g. 9router's marquee, a label on a vertical bar): it can
  // only show a fragment, so it gets the stand-in icon.
  readonly property bool labelOverflows: {
    var b = primaryButton
    if (!vertical || !b || "iconComponent" in b || !b.text) return false
    // A lone icon-font glyph takes an icon slot, not a label's margins.
    if (b.iconLabel === true) return false
    var margin = Number(b.scaledHorizontalMargin) || 0
    return labelProbe.implicitWidth + margin * 2 > logicalBreadth + 1
  }
  Text {
    id: labelProbe
    visible: false
    textFormat: Text.PlainText
    text: root.primaryButton && root.primaryButton.text ? String(root.primaryButton.text) : ""
    font.family: root.primaryButton && root.primaryButton.fontFamily ? root.primaryButton.fontFamily : Tk.mono
    font.pixelSize: root.primaryButton && root.primaryButton.fontSize > 0 ? root.primaryButton.fontSize : 12
  }
  // Indicator-style widgets (BarIndicator) stay in the tree and keep their
  // space while inactive, but paint nothing: opacity 0 / concealed.
  readonly property bool buttonHidden: {
    var b = primaryButton
    if (!b) return false
    return b.concealed === true || b.hasVisualContent === false || Number(b.opacity) <= 0.01
  }

  // icon: fits the bar's breadth; label: a short text, turned in a column and
  // upright in a row; proxy: too long for either.
  readonly property string shape: {
    if (labelOverflows) return "proxy"
    if (vertical) {
      if (naturalWidth <= logicalBreadth + 0.5) return "icon"
      if (naturalHeight <= logicalBreadth + 0.5 && naturalWidth <= logicalBreadth * maxRotatedSpan) return "rotated"
      return "proxy"
    }
    if (naturalHeight <= logicalBreadth + 0.5 && naturalWidth <= logicalBreadth + 0.5) return "icon"
    if (naturalHeight <= logicalBreadth + 0.5 && naturalWidth <= logicalBreadth * maxRotatedSpan) return "label"
    return "proxy"
  }
  readonly property bool compactProxy: shape === "proxy" || placeholder

  // Pinned, but the widget is painting nothing (an indicator waiting for its
  // service, like the location widget with its daemon stopped). It keeps its
  // cell and a stand-in that opens it -- otherwise a widget you pinned would
  // be missing from the bar with no way to reach its panel. Unpinned, it
  // collapses instead, so the pill stays clean.
  property bool pinned: true
  readonly property bool placeholder: pinned && buttonHidden && activeItem !== null && activeItem.visible

  // `visible` of the item is its effective visibility, so the slot never hides
  // itself on it (that would latch it hidden). Like the stock bar, a widget
  // with nothing to show gets a zero-height slot, which Column skips. So does
  // one that sizes itself to nothing (Omarchy's Indicators with none active):
  // the icon shape would otherwise round its zero length up to a whole cell.
  readonly property bool empty: naturalWidth <= 0.5 || naturalHeight <= 0.5
  readonly property bool shown: activeItem !== null && activeItem.visible
    && !empty && (!buttonHidden || pinned)
  // An icon button is iconSlot long on the bar's axis on an Omarchy bar (tall
  // in a column, wide in a row): give it one uniform cell. Anything longer is a
  // stack and keeps its own length.
  readonly property real stageWidth: {
    if (shape !== "icon") return vertical ? naturalWidth : Math.max(1, naturalWidth)
    if (vertical) return logicalBreadth
    return naturalWidth > Style.bar.iconSlot + 1 ? naturalWidth : logicalCell
  }
  readonly property real stageHeight: {
    if (shape !== "icon") return Math.max(1, naturalHeight)
    if (!vertical) return logicalBreadth
    return naturalHeight > Style.bar.iconSlot + 1 ? naturalHeight : logicalCell
  }
  // How much of the bar the slot takes, along it: the widget's whole length,
  // or, as an idle stack, the stack's on the way to it.
  readonly property real fullLen: placeholder ? cellLen
    : shape === "icon" ? (vertical ? stageHeight : stageWidth) * iconScale
    : shape === "rotated" || shape === "label" ? naturalWidth * iconScale
    : cellLen
  // The icon shape's length along the bar for a widget `natural` long in
  // Omarchy units (stageWidth/stageHeight, scaled).
  function iconLen(natural) {
    return (natural > Style.bar.iconSlot + 1 ? natural : logicalCell) * iconScale
  }
  // Where the slot is heading. An indicator host revealed on hover goes back
  // to its active indicators alone once the pointer leaves, and that length
  // is worked out rather than measured: it is only measurable after the
  // reveal is dropped, and the reveal is held until the slot is back there
  // (`closing`), so the inactive indicators are clipped away as the slot
  // shrinks instead of vanishing first. Every indicator is one status cell.
  readonly property bool revealShown: indicatorHost && activeItem.revealInactiveIndicators === true
    && activeItem.alwaysShowIndicators !== true
  readonly property real targetLen: idleStack ? stackLen + (fullLen - stackLen) * Math.min(1, spread)
    : revealShown && !revealHeld && shape === "icon" && !placeholder
      ? iconLen(activeItem.activeIndicatorIds.length * stackCell)
    : fullLen
  // The length drawn: glides to targetLen on Caelestia's spatial curve, as the
  // stack's spread does (which drives it directly while stacked).
  property real visualLen: targetLen
  Behavior on visualLen {
    enabled: root.lenAnimated && !root.idleStack
    Anim {}
  }
  // Not at start-up, nor when the slot appears or goes: only a shown widget
  // changing length glides.
  property bool lenAnimated: false
  Timer { id: lenAnimArm; interval: 0; onTriggered: root.lenAnimated = root.shown && !root.collapsed }
  onShownChanged: { lenAnimated = false; lenAnimArm.restart() }
  onCollapsedChanged: { lenAnimated = false; lenAnimArm.restart() }
  readonly property bool closing: indicatorHost && !idleStack && visualLen > targetLen + 0.5

  // An indicator host (Omarchy's Indicators: `activeIndicatorIds` and
  // `revealInactiveIndicators`) with none active is drawn as a stack of dim
  // chips, one per indicator, instead of taking no room; hovering it spreads
  // the chips out into the indicators themselves. With one active it is the
  // widget as it is, and hovering it reveals the rest, as on Omarchy's bar.
  // Set once per widget (onActiveItemChanged): as a binding it loops through
  // the reveal it turns on.
  property bool indicatorHost: false
  // Set alongside indicatorHost so the inTraySection Binding never reads the
  // item it changes from its own target expression.
  property var revealTarget: null
  // Not measured: the widget only has a size once the stack holds it revealed.
  readonly property bool idleStack: indicatorHost && !!activeItem.activeIndicatorIds
    && activeItem.activeIndicatorIds.length === 0
    && !!activeItem.indicatorEntries && activeItem.indicatorEntries.length > 0
  // The indicators are a row (a column on a vertical bar) of status cells.
  readonly property real stackCell: Style.bar.statusSlot
  readonly property int stackCount: idleStack ? Math.round((vertical ? naturalHeight : naturalWidth) / stackCell) : 0
  readonly property real chipLen: stackCell * iconScale
  // Chips shown while stacked, the last in front: round discs tinted in the
  // status icons' colour in a cascade, as GitHub Primer's AvatarStack -- each
  // disc behind the front one has the next chip cut out of it with a clean gap
  // so translucent discs never overlap, each a fainter tint and slightly
  // smaller. Only the front disc shows its glyph while stacked.
  readonly property int stackShown: Math.min(stackCount, 3)
  readonly property real chipDisc: Math.round(Tk.barInner * 0.82)
  readonly property real stackNear: Math.round(chipDisc * 0.55)
  readonly property real stackFar: Math.round(chipDisc * 0.35)
  // Where chip i sits along the stack, from its start.
  function stackPos(i) {
    let at = 0
    for (let j = 0; j < Math.min(i, stackShown - 1); j++) at += j + 1 === stackShown - 1 ? stackNear : stackFar
    return at
  }
  // Stacked, the chips are discs; spread out, cells.
  readonly property real stackLen: chipDisc + stackPos(stackShown - 1)
  // 0 stacked, 1 spread out.
  property real spread: idleStack && !revealHeld ? 0 : 1
  Behavior on spread { Anim {} }
  readonly property bool stacked: idleStack && !(revealHeld && spread >= 0.999)

  // Unpinned and the pill's overflow closed: the widget keeps running (its
  // state, IPC and popups stay alive), it just takes no room.
  property bool collapsed: false
  // The pointer is on it (SinglePluginEntry.revealHeld).
  property bool revealHeld: false
  // Held while stacked (the stack is drawn from the revealed indicators) and
  // while closing (the slot clips them away before they go).
  readonly property bool revealWanted: revealHeld || idleStack || closing

  readonly property real takenLen: shown && !collapsed ? Math.round(visualLen) : 0
  implicitWidth: vertical ? Tk.barInner : takenLen
  implicitHeight: vertical ? takenLen : Tk.barInner
  width: implicitWidth
  height: implicitHeight
  // Scaling, turning and the proxy never let a widget paint over its
  // neighbours or outside the pill; Qt Quick also drops input outside a clip.
  clip: true

  // Category → stand-in icon for the proxy, so two wide plugins don't look
  // alike (BarLayout.categoryIcon; unknown categories get the extension icon).
  readonly property string proxyIcon: {
    return BarLayout.categoryIcon(moduleMetadata ? moduleMetadata.category : "")
  }

  // Hosted text is drawn as curves. Omarchy widgets use Native or
  // distance-field text, both hinted for one pixel size (scaled, they blur)
  // and both take GTK's subpixel (RGB) AA, which fringes red and blue once a
  // label is turned. Curve text has no subpixel pass and is exact at any scale
  // or angle. Only how the bar mark is drawn changes, never what it shows;
  // popups are separate windows and are not visual children.
  function adoptTextRendering(item, depth) {
    if (!item || depth > 16) return
    try {
      if ("renderType" in item && item.renderType !== Text.CurveRendering) item.renderType = Text.CurveRendering
    } catch (e) {}
    var kids = item.children
    if (!kids) return
    for (var i = 0; i < kids.length; i++) adoptTextRendering(kids[i], depth + 1)
  }
  function refreshRendering() { adoptTextRendering(activeItem, 0) }

  function findPrimaryButton(item) {
    if (!item) return null
    var queue = [{ it: item, d: 0 }]
    while (queue.length) {
      var n = queue.shift()
      if (typeof n.it.triggerPress === "function") return n.it
      if (n.d >= 5 || !n.it.children) continue
      for (var i = 0; i < n.it.children.length; i++) queue.push({ it: n.it.children[i], d: n.d + 1 })
    }
    return null
  }

  // Deferred set-up. A Timer rather than Qt.callLater: it dies with the slot,
  // so nothing runs against a destroyed slot when the shell reloads plugins.
  function settleLater() { settleTimer.restart() }
  Timer {
    id: settleTimer
    interval: 0
    onTriggered: {
      root.injectProps()
      root.primaryButton = root.findPrimaryButton(root.activeItem)
      root.refreshRendering()
      root.resolveCompatibilitySurface()
    }
  }
  // Content that appears later (a label turned on, a Loader) changes the size.
  onNaturalWidthChanged: settleLater()
  onNaturalHeightChanged: settleLater()

  function triggerCompactAction(button) {
    if (primaryButton && primaryButton.visible !== false) {
      primaryButton.triggerPress(button)
      return
    }
    var targets = bar && bar.clickTargets ? bar.clickTargets : []
    for (var i = targets.length - 1; i >= 0; i--) {
      var target = targets[i]
      if (target && target.visible !== false && typeof target.triggerPress === "function") {
        target.triggerPress(button)
        return
      }
    }
    if (button === Qt.LeftButton && activeItem) {
      if (typeof activeItem.toggle === "function") activeItem.toggle()
      else if (typeof activeItem.open === "function") activeItem.open()
    }
  }

  // Host panel popup placement correction for screen-sized window:
  // Omarchy KeyboardPanel/PopupCard derive their perpendicular offset from
  // anchorWindow.width. Because Omacale's window spans the full screen (1920px),
  // KeyboardPanel mistook the whole screen for the bar and projected the card
  // off-screen to the right (x: 1928px) while crushing its width to 120px.
  // These bindings repair x, y, width, and style the card with Caelestia tokens.
  property var compatibilityPanel: null
  property var compatibilityCard: null

  function isPanelCandidate(candidate) {
    if (!candidate || (typeof candidate !== "object" && typeof candidate !== "function")) return false
    try {
      return "anchorItem" in candidate
        && "cardOrigin" in candidate
        && "contentWidth" in candidate
        && "open" in candidate
    } catch (e) {
      return false
    }
  }

  function findCompatibilityPanel(owner) {
    if (!owner) return null
    var queue = [owner]
    var seen = []
    while (queue.length > 0 && seen.length < 64) {
      var curr = queue.shift()
      if (!curr || seen.indexOf(curr) >= 0) continue
      seen.push(curr)
      if (isPanelCandidate(curr)) return curr

      if (curr.children) {
        for (var i = 0; i < curr.children.length; i++) queue.push(curr.children[i])
      }
      if (curr.data) {
        for (var j = 0; j < curr.data.length; j++) queue.push(curr.data[j])
      }
      // Follow Loader.item if present
      try {
        if (curr.item && typeof curr.item === "object") queue.push(curr.item)
      } catch (e) {}
    }
    return null
  }

  function findCompatibilityCard(panel) {
    if (!panel) return null
    var objects = []
    if (panel.contentItem && panel.contentItem.children) objects = objects.concat(panel.contentItem.children)
    if (panel.data) objects = objects.concat(panel.data)
    if (panel.children) objects = objects.concat(panel.children)
    for (var i = 0; i < objects.length; i++) {
      var c = objects[i]
      if (c && "contentTopInset" in c && "radius" in c && "color" in c) return c
    }
    return null
  }

  function resolveCompatibilitySurface() {
    compatibilityPanel = findCompatibilityPanel(activeItem)
    compatibilityCard = findCompatibilityCard(compatibilityPanel)
  }

  // The card sits against the bar's edge, a gap off it, and is centred on the
  // slot along the bar. Both are worked out in the space KeyboardPanel uses
  // (the bar window's content item), and measured from the slot's own middle,
  // not KeyboardPanel's anchorScreenPos: that is the widget's (0,0), which a
  // scaled or turned widget moves to a corner.
  readonly property real hostedCardW: Math.max(340, compatibilityPanel ? Number(compatibilityPanel.contentWidth) || 340 : 340)
  readonly property point hostedCentre: {
    if (!cardSurfaceActive) return Qt.point(0, 0)
    var win = compatibilityPanel.anchorWindow
    var space = win && win.contentItem ? win.contentItem : null
    return root.mapToItem(space, root.width / 2, root.height / 2)
  }
  readonly property real hostedScreenW: {
    var win = compatibilityPanel ? compatibilityPanel.anchorWindow : null
    return (compatibilityPanel ? Number(compatibilityPanel.screenW) : 0) || (win ? Number(win.width) : 0) || 1920
  }
  readonly property real hostedScreenH: {
    var win = compatibilityPanel ? compatibilityPanel.anchorWindow : null
    return (compatibilityPanel ? Number(compatibilityPanel.screenH) : 0) || (win ? Number(win.height) : 0) || 1080
  }
  readonly property real hostedCardX: {
    if (!cardSurfaceActive) return 0
    var edge = Tk.barZone + Tk.spacing.medium
    if (root.edge === "left") return edge
    if (root.edge === "right") return hostedScreenW - hostedCardW - edge
    return Math.round(Math.max(Tk.padding.medium, Math.min(hostedCentre.x - hostedCardW / 2, hostedScreenW - hostedCardW - Tk.padding.medium)))
  }
  readonly property real hostedCardY: {
    if (!cardSurfaceActive) return 0
    var cardH = Number(compatibilityCard.height) || 300
    var edge = Tk.barZone + Tk.spacing.medium
    if (root.edge === "top") return edge
    if (root.edge === "bottom") return hostedScreenH - cardH - edge
    return Math.round(Math.max(Tk.padding.medium, Math.min(hostedCentre.y - cardH / 2, hostedScreenH - cardH - Tk.padding.medium)))
  }

  readonly property bool cardSurfaceActive: compatibilityPanel !== null && compatibilityCard !== null && (compatibilityPanel.open || compatibilityCard.opacity > 0)

  // KeyboardPanel takes the anchor window's width for the bar's width, and
  // Omacale's window is the whole screen. Every sum it builds on that is then
  // wrong: the card's own x (barW + gap), the room it thinks is left for the
  // card (screenW - barW - gap - margin, which clamps to its 120px floor and
  // cuts the content off), and the "bar strip" it forwards clicks in (the
  // whole screen). `gap` is its one writable term in all three, so correcting
  // it fixes all three: barW + gap becomes the real bar edge plus a gap. If
  // the anchor window is ever bar-sized, this leaves a plain gap behind.
  readonly property real panelGap: {
    // Omarchy 4.6's KeyboardPanel builds those sums on `barThickness` (the
    // facade's barSizeFor) instead; before that, on the window's width on a
    // column, its height on a row.
    const thickness = compatibilityPanel ? compatibilityPanel.barThickness : undefined
    const across = !compatibilityPanel ? 0
      : thickness !== undefined ? Number(thickness) || 0
      : Number(vertical ? compatibilityPanel.barW : compatibilityPanel.barH) || 0
    return Math.round(Tk.barZone + Tk.spacing.medium - across)
  }
  Binding {
    target: root.compatibilityPanel
    property: "gap"
    value: root.panelGap
    when: root.compatibilityPanel !== null
    restoreMode: Binding.RestoreNone
  }

  // Anchor the popup card directly next to Omacale's bar, and along the bar
  // with the widget icon
  Binding {
    target: root.compatibilityCard
    property: "x"
    value: root.hostedCardX
    when: root.cardSurfaceActive
    restoreMode: Binding.RestoreNone
  }
  Binding {
    target: root.compatibilityCard
    property: "y"
    value: root.hostedCardY
    when: root.cardSurfaceActive
    restoreMode: Binding.RestoreNone
  }

  // With the gap corrected the panel sizes its own card again (each asks for
  // its own width, 380-560 in Omarchy's panels). This is only a floor, for a
  // panel that still reports a crushed width.
  Binding {
    target: root.compatibilityCard
    property: "width"
    value: root.hostedCardW
    when: root.cardSurfaceActive
    restoreMode: Binding.RestoreNone
  }

  // Caelestia M3 surface styling. While transparency is on, use the drawers'
  // own surface so the card clears the blur floor matched by Bar.applyBlur.
  Binding {
    target: root.compatibilityCard
    property: "color"
    value: Colours.transparent ? Colours.m3surface : Colours.m3surfaceContainer
    when: root.cardSurfaceActive
    restoreMode: Binding.RestoreNone
  }

  // Caelestia 24px container radius
  Binding {
    target: root.compatibilityCard
    property: "radius"
    value: Tk.rounding.large
    when: root.cardSurfaceActive
    restoreMode: Binding.RestoreNone
  }

  // Caelestia M3 outline
  Binding {
    target: root.compatibilityCard
    property: "borderSpec"
    value: ({
      color: Colours.m3outlineVariant,
      widths: { top: 1, right: 1, bottom: 1, left: 1 },
      gradient: { colors: [], angle: 0, enabled: false }
    })
    when: root.cardSurfaceActive
    restoreMode: Binding.RestoreNone
  }

  // Omarchy-unit stage, scaled (and for a label, turned) about its centre.
  // Along the bar the stage is centred, except an indicator host: its
  // active indicators stay at Omarchy's fixed edge (the end, as Omacale gives
  // no fixedEdge; the start with fixedAtStart) while the slot grows or
  // shrinks on the other side, uncovering or clipping the inactive ones.
  readonly property real stageAlign: indicatorHost && shape === "icon"
    ? (activeItem.fixedAtStart === true ? 0 : 1) : 0.5
  // Where the stage item goes along an axis `slotLen` long, for an item
  // `itemLen` long drawn `drawnLen` long (scaled and turned about its centre).
  function stagePos(slotLen, itemLen, drawnLen, align) {
    return (slotLen - drawnLen) * align + drawnLen / 2 - itemLen / 2
  }
  Item {
    id: stage
    readonly property real drawnLen: (root.shape === "rotated" ? root.stageWidth
      : root.vertical ? root.stageHeight : root.stageWidth) * root.iconScale
    x: root.vertical ? (root.width - width) / 2 : root.stagePos(root.width, width, drawnLen, root.stageAlign)
    y: root.vertical ? root.stagePos(root.height, height, drawnLen, root.stageAlign) : (root.height - height) / 2
    width: root.stageWidth
    height: root.stageHeight
    scale: root.iconScale
    rotation: root.shape === "rotated" ? 90 : 0
    opacity: root.compactProxy ? 0 : 1

    // No Loader: the widget is created with bar, moduleName and settings as
    // initial properties, so they are already set when its own
    // Component.onCompleted runs. Assigned afterwards (as Loader.onLoaded
    // and the stock bar do), a widget that starts work on completion runs it
    // with default settings -- toggl-track then logged into its own plugin
    // folder, which makes the shell reload every plugin, forever.
  }

  // Declared after the stage: children are destroyed in order, so the
  // widget goes before the facade it calls on its way out.
  PluginBarFacade {
    id: facade
    host: root.host
    moduleName: root.moduleName
    position: root.edge
    vertical: root.vertical
    // Older Omarchy Indicators reads this; newer ones use inTraySection below.
    centerSectionRevealHeld: root.revealWanted
  }

  // Newer Omarchy Indicators reveals inactive indicators on BarWidget.inTraySection
  // instead of bar.centerSectionRevealHeld.
  Binding {
    target: root.revealTarget
    property: "inTraySection"
    value: root.revealWanted
    restoreMode: Binding.RestoreNone
  }

  // The idle stack: an avatar stack of translucent discs tinted in the status
  // icons' colour while stacked, each cut out where the next one sits so they
  // never overlap; the last cell is in front with its dim icon recoloured to
  // the status icons' colour and plain crescents peeking out behind it. The
  // rest wait hidden under the farthest disc and fade in via `raw` as the
  // stack spreads.
  Item {
    id: stackView
    anchors.fill: parent
    visible: root.stacked
    readonly property real sp: Math.min(1, root.spread)
    // Stacked chips are drawn at the status icons' size; spread out, at the widget's own.
    readonly property real grow: 1 + 0.1 * Math.max(0, 1 - root.spread)
    // Position of chip i along the stack (centred on its disc while stacked).
    function chipAt(i) {
      const slot = i - (root.stackCount - root.stackShown)
      return ((slot < 0 ? 0 : root.stackPos(slot)) - (root.chipLen - root.chipDisc) / 2) * (1 - sp) + i * root.chipLen * sp
    }

    Repeater {
      model: stackView.visible ? root.stackCount : 0
      Item {
        id: chip
        required property int index
        // The last cells are the ones shown: the very last in front, where the
        // widget ends, so it stays put while the rest spread out before it.
        readonly property int slot: index - (root.stackCount - root.stackShown)
        readonly property bool extra: slot < 0
        // 0 for the front chip, 1 for the one behind it, ...
        readonly property int depth: extra ? root.stackShown : root.stackShown - 1 - slot
        // The cell is centred on its disc while stacked.
        readonly property real at: stackView.chipAt(index)
        readonly property real next: stackView.chipAt(index + 1)
        x: root.vertical ? 0 : at
        y: root.vertical ? at : 0
        width: root.vertical ? stackView.width : root.chipLen
        height: root.vertical ? root.chipLen : stackView.height
        z: extra ? -1 : slot
        // Shown chips stay at full opacity while stacked (each disc is cut out
        // where the next sits, so translucent tints don't overlap); extra chips
        // start hidden and fade in as the stack spreads.
        opacity: extra ? stackView.sp : 1
        scale: 1 - Math.min(depth, 2) * 0.08 * (1 - stackView.sp)

        ShaderEffectSource {
          id: cell
          anchors.centerIn: parent
          sourceItem: stage
          hideSource: true
          sourceRect: root.vertical ? Qt.rect(0, chip.index * root.stackCell, root.stageWidth, root.stackCell)
            : Qt.rect(chip.index * root.stackCell, 0, root.stackCell, root.stageHeight)
          width: sourceRect.width * root.iconScale * stackView.grow
          height: sourceRect.height * root.iconScale * stackView.grow
          textureSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
          smooth: true
          // Only the mask; the cell is drawn by `raw` and the fill below.
          visible: false
          layer.enabled: true
          layer.smooth: true
          layer.textureSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
        }
        ShaderEffectSource {
          anchors.fill: cell
          sourceItem: cell
          opacity: stackView.sp
        }
        Shape {
          id: disc
          anchors.centerIn: parent
          width: root.chipDisc
          height: width
          visible: !chip.extra && opacity > 0
          opacity: 1 - stackView.sp
          // Drawn as a column; a row's chips peek out to the left.
          rotation: root.vertical ? 0 : -90
          preferredRendererType: Shape.CurveRenderer
          // The next chip, in this one's own (scaled) units: how far along it sits and
          // its radius with the gap. They meet at `along` from this disc's centre.
          readonly property real r: width / 2
          readonly property real step: (chip.next - chip.at) / chip.scale
          readonly property real cutR: r * (1 - Math.max(0, chip.depth - 1) * 0.08 * (1 - stackView.sp)) / chip.scale + Tk.px(2)
          readonly property real along: step > 0 ? (step * step + r * r - cutR * cutR) / (2 * step) : r
          readonly property bool cut: chip.depth > 0 && Math.abs(along) < r
          readonly property real half: cut ? Math.sqrt(r * r - along * along) : 0
          ShapePath {
            strokeWidth: -1
            fillColor: Qt.alpha(Colours.m3secondary, chip.depth === 0 ? 0.26 : chip.depth === 1 ? 0.17 : 0.10)
            startX: disc.cut ? disc.r - disc.half : 0
            startY: disc.cut ? disc.r + disc.along : disc.r
            PathArc { // over the top, clockwise
              x: disc.cut ? disc.r + disc.half : disc.width
              y: disc.cut ? disc.r + disc.along : disc.r
              radiusX: disc.r; radiusY: disc.r
              useLargeArc: disc.cut && disc.along > 0
              direction: PathArc.Clockwise
            }
            PathArc { // back along the next chip's edge, or round the bottom
              x: disc.cut ? disc.r - disc.half : 0
              y: disc.cut ? disc.r + disc.along : disc.r
              radiusX: disc.cut ? disc.cutR : disc.r; radiusY: radiusX
              useLargeArc: false
              direction: disc.cut ? PathArc.Counterclockwise : PathArc.Clockwise
            }
          }
        }
        // Only the front chip shows a glyph while stacked; the discs behind it
        // are plain translucent crescents. Its dim icon (alpha ~0.4-0.6) is filled
        // with the status icons' colour (as ColouredIcon), supersampled at 2x.
        // Qt maps threshold t and spread s to [t*(1+s)-s, t*(1+s)], so 1/3 and
        // 0.5 ramp from 0 to 0.5: transparent stays clear and the body fills.
        Rectangle {
          anchors.fill: cell
          visible: chip.depth === 0
          color: Colours.m3secondary
          opacity: 1 - stackView.sp
          layer.enabled: visible
          layer.smooth: true
          layer.textureSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
          layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cell
            maskThresholdMin: 1 / 3
            maskSpreadAtMin: 0.5
          }
        }
      }
    }
  }


  // The fallback is deliberately owned by Omacale rather than inferred from
  // a plugin's text tree. That avoids hiding arbitrary plugin state or
  // hardcoding special cases while ensuring no label can bleed outside the
  // Caelestia pill.
  Item {
    id: compactButton
    anchors.fill: parent
    visible: root.compactProxy
    z: 10

    MIcon {
      anchors.centerIn: parent
      text: root.proxyIcon
      // Dimmed while the widget itself has nothing to show, as Omarchy dims
      // an indicator that is not active.
      color: root.placeholder ? Colours.m3outline : Colours.m3secondary
    }
    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      cursorShape: Qt.PointingHandCursor
      onEntered: root.host.showTooltip(compactButton, root.placeholder ? root.displayName + " · idle" : root.displayName)
      onExited: root.host.hideTooltip(compactButton)
      onClicked: function(mouse) { root.triggerCompactAction(mouse.button) }
    }
  }

  Connections {
    target: root.activeItem
    ignoreUnknownSignals: true
    function onOpenedChanged() {
      if (root.activeItem) {
        root.resolveCompatibilitySurface()
        if (root.activeItem.opened) {
          if (root.host && typeof root.host.requestPopout === "function")
            root.host.requestPopout(root.activeItem)
        } else {
          if (root.host && typeof root.host.releasePopout === "function")
            root.host.releasePopout(root.activeItem)
        }
      }
    }
  }

  Connections {
    target: root.compatibilityPanel
    ignoreUnknownSignals: true
    function onOpenChanged() {
      if (root.compatibilityPanel) {
        if (root.compatibilityPanel.open) {
          if (root.host && typeof root.host.requestPopout === "function")
            root.host.requestPopout(root.activeItem)
        } else {
          if (root.host && typeof root.host.releasePopout === "function")
            root.host.releasePopout(root.activeItem)
        }
      }
    }
  }

  onActiveItemChanged: {
    primaryButton = null
    indicatorHost = !!activeItem && "activeIndicatorIds" in activeItem && "revealInactiveIndicators" in activeItem
    revealTarget = indicatorHost && "inTraySection" in activeItem ? activeItem : null
    settleLater()
  }

  function createItem() {
    var comp = registryComponent
    if (activeItem) {
      var old = activeItem
      activeItem = null
      old.destroy()
    }
    if (!comp || comp.status !== Component.Ready) return
    var item = null, why = ""
    try {
      item = comp.createObject(stage, {
        bar: root.bar,
        moduleName: root.moduleName,
        settings: root.moduleSettings
      })
    } catch (e) {
      why = String(e)
      console.warn("omacale: bar widget " + root.moduleName + " failed to start: " + e)
    }
    // A widget that won't start (an Omarchy update changed what it expects)
    // takes no room, and Settings › Taskbar says so on its row.
    PluginService.setWidgetError(root.moduleName, item ? "" : (why || comp.errorString() || "it didn't start"))
    if (!item) return
    item.anchors.fill = stage
    activeItem = item
  }
  // The same Component (the registry re-registers on every rescan) keeps the
  // live widget; only a different one replaces it.
  property var createdFrom: null
  onRegistryComponentChanged: {
    if (registryComponent === createdFrom) return
    createdFrom = registryComponent
    createItem()
  }
  onModuleSettingsChanged: injectProps()

  function injectProps() {
    var target = activeItem
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("moduleName" in target) target.moduleName = root.moduleName
    if ("settings" in target) target.settings = root.moduleSettings
  }

  Component.onCompleted: {
    host.registerPluginSlot(root)
    registered = true
  }
  Component.onDestruction: {
    if (host) host.unregisterPluginSlot(root)
    // See Bar.retireFacade: the widget outlives this slot's context.
    if (activeItem && host && typeof host.retireFacade === "function" && "bar" in activeItem) {
      const r = host.retireFacade(facade, moduleName)
      if (r) activeItem.bar = r
    }
  }
}
