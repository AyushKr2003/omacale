pragma ComponentBehavior: Bound

import QtQuick
import "../.."
import "PowerDial.js" as Dial

// Interactive radial power hub view: backdrop, reference-scaled centre column,
// corner dial, emblem pocket, stationary power handle, and input handlers
// (ported from the fork's PowerView.qml).
Item {
  id: root

  signal dismissed()
  signal actionRequested(string action)

  property var actions: []

  property bool twelveHourClock: Sys.h12
  property string barPosition: "left"
  property real borderThickness: 10
  property real borderRounding: 25

  property string logoIcon: "omarchy"
  property string mascotPath: ""
  property real mascotSpeed: 0.7
  property int mascotRevision: 0
  property string idleHeroShape: "flower"
  property string dialStyle: "rim"

  property real reveal: 1
  property real backdropReveal: reveal
  property real contentReveal: 1
  property real clockReveal: contentReveal
  property real detailsReveal: contentReveal
  property real dialReveal: contentReveal
  property real cornerReveal: 1
  property real dialExpansion: 1
  property real handleMorph: Math.max(0, Math.min(1, cornerReveal))
  property font normalPowerFont: Qt.font({ family: Tk.icon, pointSize: 16.5 })
  property color normalPowerColour: Colours.m3error
  // The handle turns into the bar's power button only when it sits on one.
  property bool powerAnchored: false
  property bool acceptingInput: true
  property bool trackingPointer: acceptingInput
  property bool confirmDangerous: true
  property bool statusChipsEnabled: true
  property bool recordingActive: false
  property bool keepAwakeActive: false
  readonly property bool hasStatusChips: statusChipsEnabled && (recordingActive || keepAwakeActive)
  property bool pointerInitialized: false
  property bool initializingPointer: false
  property int selected: -1
  property real angle: 0
  property bool dragging: false
  property bool pressedOnCenter: false
  property string armedActionId: ""
  property real wheelAccum: 0
  property date now: new Date()

  // Scale down with screen size and UI scale below 1.0 (never enlarge past 1x).
  readonly property real unit: (width > 0 && height > 0)
    ? Math.max(0.25, Math.min(width / 1920, height / 1200) * Math.min(1, Tk.uiScale))
    : 1
  readonly property var cornerInfo: Dial.cornerFor(barPosition)
  readonly property bool flipDialX: cornerInfo.flipX
  readonly property bool flipDialY: cornerInfo.flipY
  readonly property real logicalCenterX: flipDialX ? width - centerX : centerX
  readonly property real logicalCenterY: flipDialY ? height - centerY : centerY
  property real railWidth: 58 * unit
  property point dialOrigin: Qt.point(28 * unit, height - 32 * unit)
  readonly property real centerX: dialOrigin.x
  readonly property real centerY: dialOrigin.y
  readonly property real handleScale: Math.min(unit, Math.max(1, railWidth - 4) / 54)

  readonly property var action: (selected >= 0 && selected < actions.length) ? actions[selected] : null
  readonly property bool isDanger: action !== null && action.dangerous === true
  readonly property color accent: isDanger ? Colours.m3error : Colours.m3primary
  readonly property color accentForeground: isDanger ? Colours.m3onError : Colours.m3onPrimary

  property color baseColour: Colours.palette.m3surfaceContainerLowest
  property color panelColour: Colours.palette.m3surface
  property color panelEdgeColour: Colours.palette.m3surfaceContainerHigh
  property color optionColour: Colours.m3surfaceContainerHigh
  property color glowColor: accent
  property color displayAccent: accent
  property color displayForeground: accentForeground

  readonly property string hoursText: root.twelveHourClock
    ? Qt.formatDateTime(root.now, "hh AP").split(" ")[0]
    : Qt.formatDateTime(root.now, "HH")
  readonly property string minutesText: Qt.formatDateTime(root.now, "mm")
  readonly property string amPmText: root.twelveHourClock ? Qt.formatDateTime(root.now, "AP") : ""
  readonly property string dateText: Qt.locale().toString(root.now, "dddd • d MMM").toUpperCase()

  function resolvedAssetUrl(path, rev) {
    if (!path) return ""
    const base = path.includes("://") ? path : ("file://" + path)
    return rev > 0 ? (base + "?v=" + rev) : base
  }

  function reset() {
    selected = -1
    angle = 0
    dragging = false
    pressedOnCenter = false
    armedActionId = ""
    wheelAccum = 0
    confirmResetTimer.stop()
    wheelResetTimer.stop()
    pointerInitialized = false
    now = new Date()
    if (visible) forceActiveFocus()
  }

  function initializePointer(x, y) {
    initializingPointer = true
    reset()
    updatePointer(x, y)
    pointerInitialized = true
    initializingPointer = false
  }

  function clearSelection() {
    selected = -1
    angle = 0
  }

  function updatePointer(x, y) {
    const local = Dial.toDialSpace(x - centerX, y - centerY, barPosition)
    const distance = Math.sqrt(local.x * local.x + local.y * local.y) / unit
    selected = Dial.selectionAt(local.x, local.y, unit, actions)
    angle = (distance < 64 || !actions.length) ? 0 : Math.max(0, Math.min(90, Dial.angleAt(local.x, local.y)))
  }

  function step(direction) {
    if (!actions || actions.length === 0) return
    selected = selected < 0
      ? (direction > 0 ? 0 : actions.length - 1)
      : (selected + direction + actions.length) % actions.length
    angle = actions[selected].angle
  }

  function activate() {
    if (!acceptingInput || selected < 0 || selected >= actions.length) return
    const act = actions[selected]
    if (confirmDangerous && (act.confirmable === true || act.dangerous === true) && armedActionId !== act.id) {
      armedActionId = act.id
      confirmResetTimer.restart()
      return
    }
    armedActionId = ""
    confirmResetTimer.stop()
    actionRequested(act.id)
  }

  // The sleep probe can drop an action after opening: the selection follows
  // its action, never the index.
  property string selectedId: ""
  onActionsChanged: {
    const i = selectedId ? actions.findIndex(a => a.id === selectedId) : -1
    armedActionId = ""
    if (i !== selected) selected = i
    if (i >= 0) angle = actions[i].angle
  }

  focus: visible
  onSelectedChanged: {
    selectedId = selected >= 0 && selected < actions.length ? actions[selected].id : ""
    if (!action || action.id !== armedActionId) {
      armedActionId = ""
      confirmResetTimer.stop()
    }
  }
  onVisibleChanged: {
    if (visible) {
      now = new Date()
      forceActiveFocus()
    }
  }
  Component.onCompleted: reset()

  Behavior on glowColor {
    enabled: !root.initializingPointer
    CAnim {}
  }
  Behavior on displayAccent {
    enabled: !root.initializingPointer
    CAnim {}
  }
  Behavior on displayForeground {
    enabled: !root.initializingPointer
    CAnim {}
  }

  // Only ticks while the view is visible (never while closed).
  Timer {
    interval: 1000
    running: root.visible
    repeat: true
    onTriggered: root.now = new Date()
  }

  Timer {
    id: confirmResetTimer
    interval: 4000
    onTriggered: root.armedActionId = ""
  }

  Timer {
    id: wheelResetTimer
    interval: 180
    onTriggered: root.wheelAccum = 0
  }

  PowerBackdrop {
    anchors.fill: parent
    unit: root.unit
    centerX: root.centerX
    centerY: root.centerY
    railWidth: root.railWidth
    barPosition: root.barPosition
    borderThickness: root.borderThickness
    borderRounding: root.borderRounding
    cornerReveal: root.cornerReveal
    frameReveal: root.reveal
    backdropReveal: root.backdropReveal
    baseColour: root.baseColour
    panelColour: root.panelColour
    panelEdgeColour: root.panelEdgeColour
    outlineColour: Colours.m3outlineVariant
    glowColour: root.glowColor
  }

  // Reference-scaled centre column: parts are offset from the vertical centre
  // in 1200-high reference px so they scale as one group on every aspect ratio.
  Item {
    width: root.width / root.unit
    height: root.height / root.unit
    scale: root.unit
    transformOrigin: Item.TopLeft

    Item {
      id: clock
      x: parent.width / 2 - width / 2
      y: Dial.centerOffsetY(0.095, parent.height) + (1 - root.clockReveal) * 20
      width: timeRow.implicitWidth
      height: timeRow.implicitHeight
      opacity: Math.max(0, Math.min(1, root.clockReveal))
      scale: 0.92 + 0.08 * root.clockReveal
      transformOrigin: Item.Center

      Row {
        id: timeRow
        spacing: 14

        MText {
          renderType: Text.CurveRendering
          text: root.hoursText
          color: Colours.m3primary
          font.pointSize: 168
          weight: 750
          axes: ({ "wdth": 30, "ROND": 100, "opsz": 224 })
        }

        Column {
          spacing: 10
          anchors.top: parent.top

          MText {
            renderType: Text.CurveRendering
            text: root.minutesText
            color: Colours.m3secondary
            font.pointSize: root.twelveHourClock ? 93 : 168
            weight: 750
            axes: ({ "wdth": 30, "ROND": 100, "opsz": root.twelveHourClock ? 124 : 224 })
          }

          Rectangle {
            visible: root.twelveHourClock && root.amPmText !== ""
            width: parent.width
            height: amPmTextItem.implicitHeight + 18
            radius: 16
            color: Colours.m3surfaceContainerHigh

            MText {
              id: amPmTextItem
              renderType: Text.CurveRendering
              anchors.centerIn: parent
              text: root.amPmText
              color: Colours.m3onSurface
              font.pointSize: 31.5
              weight: 700
              axes: ({ "wdth": 30, "ROND": 100, "opsz": 42 })
            }
          }
        }
      }
    }

    MText {
      anchors.horizontalCenter: parent.horizontalCenter
      y: Dial.centerOffsetY(0.318, parent.height) + (1 - root.clockReveal) * 16
      opacity: Math.max(0, Math.min(1, root.clockReveal))
      scale: 0.94 + 0.06 * root.clockReveal
      transformOrigin: Item.Center
      renderType: Text.CurveRendering
      text: root.dateText
      color: Colours.m3onSurface
      font.pointSize: 18
      font.letterSpacing: 1.6
      weight: 650
      axes: ({ "ROND": 100, "opsz": 24 })
    }

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      y: Dial.centerOffsetY(0.365, parent.height) + (1 - root.detailsReveal) * 16
      spacing: 10
      visible: root.hasStatusChips
      opacity: Math.max(0, Math.min(1, root.detailsReveal))

      Rectangle {
        visible: root.statusChipsEnabled && root.recordingActive
        height: 30
        width: recordingRow.implicitWidth + 24
        radius: 15
        color: Colours.m3errorContainer

        Row {
          id: recordingRow
          anchors.centerIn: parent
          spacing: 6

          MIcon {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            text: "fiber_manual_record"
            fill: 1
            font.pointSize: 11.25
            axes: ({ "FILL": 1, "GRAD": Colours.light ? 0 : -25, "opsz": 20 })
            color: Colours.m3onErrorContainer
          }

          MText {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            text: "Recording active"
            color: Colours.m3onErrorContainer
            font.pointSize: 9.75
            weight: 600
            axes: ({ "ROND": 100, "opsz": 13 })
          }
        }
      }

      Rectangle {
        visible: root.statusChipsEnabled && root.keepAwakeActive
        height: 30
        width: keepAwakeRow.implicitWidth + 24
        radius: 15
        color: Colours.m3tertiaryContainer

        Row {
          id: keepAwakeRow
          anchors.centerIn: parent
          spacing: 6

          MIcon {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            text: "coffee"
            fill: 1
            font.pointSize: 11.25
            axes: ({ "FILL": 1, "GRAD": Colours.light ? 0 : -25, "opsz": 20 })
            color: Colours.m3onTertiaryContainer
          }

          MText {
            renderType: Text.CurveRendering
            anchors.verticalCenter: parent.verticalCenter
            text: "Keep awake on"
            color: Colours.m3onTertiaryContainer
            font.pointSize: 9.75
            weight: 600
            axes: ({ "ROND": 100, "opsz": 13 })
          }
        }
      }
    }

    PowerDetails {
      id: details
      anchors.horizontalCenter: parent.horizontalCenter
      y: Dial.centerOffsetY(root.hasStatusChips ? 0.435 : 0.405, parent.height) + (1 - root.detailsReveal) * 24
      width: 560
      height: implicitHeight
      opacity: Math.max(0, Math.min(1, root.detailsReveal))
      scale: 0.90 + 0.10 * root.detailsReveal
      transformOrigin: Item.Center
      actions: root.actions
      selected: root.selected
      immediate: root.initializingPointer || !root.visible
      dragging: root.dragging
      armedActionId: root.armedActionId
      confirmDangerous: root.confirmDangerous
      idleShape: root.idleHeroShape
    }
  }

  // Clipped viewport for diagonal dial reveal.
  Item {
    id: dialViewport
    readonly property real fullWidth: root.logicalCenterX + 450 * root.unit
    readonly property real fullY: Math.max(0, root.logicalCenterY - 450 * root.unit)
    readonly property real fullHeight: root.height - fullY

    x: root.flipDialX ? root.width : 0
    y: root.flipDialY ? height : root.height - height
    transform: Scale {
      xScale: root.flipDialX ? -1 : 1
      yScale: root.flipDialY ? -1 : 1
    }
    width: fullWidth * root.dialExpansion
    height: fullHeight * root.dialExpansion
    clip: true
    opacity: Math.max(0, Math.min(1, root.dialReveal))

    Item {
      x: -(dialViewport.fullWidth + 5 * root.unit) * (1 - root.dialExpansion)
      y: 5 * root.unit * (1 - root.dialExpansion)
      width: dialViewport.fullWidth
      height: dialViewport.fullHeight

      PowerDial {
        actions: root.actions
        width: parent.width / root.unit
        height: parent.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        centerX: root.logicalCenterX / root.unit
        centerY: (root.logicalCenterY - dialViewport.fullY) / root.unit
        flipTextX: root.flipDialX
        flipTextY: root.flipDialY
        selected: root.selected
        angle: root.angle
        accent: root.displayAccent
        accentForeground: root.displayForeground
        optionColour: root.optionColour
        immediate: root.initializingPointer
        dialStyle: root.dialStyle
        reveal: root.dialReveal
      }
    }
  }

  // Emblem inside the dial pocket: user's session.gifPath picture, else the bar logo.
  Item {
    id: mascotSlot
    readonly property real cutoutProgress: Math.max(0, Math.min(1, root.cornerReveal))
    readonly property real radialOffset: 68 * root.unit * cutoutProgress

    x: (root.flipDialX ? root.centerX - radialOffset : root.centerX + radialOffset) - width / 2
    y: (root.flipDialY ? root.centerY + radialOffset : root.centerY - radialOffset) - height / 2
    width: 92 * root.unit
    height: 92 * root.unit
    opacity: root.dialReveal * Math.max(0, Math.min(1, (root.cornerReveal - 0.18) / 0.65))
    scale: 0.72 + 0.28 * cutoutProgress
    transformOrigin: Item.Center
    visible: opacity > 0

    WavyLine {
      id: emblemHalo
      readonly property real haloRadius: mascotSlot.width * 0.62
      readonly property real pad: 14

      visible: root.dialStyle === "halo"
      anchors.centerIn: parent
      arc: true
      width: (haloRadius + pad) * 2
      height: width
      lineWidth: Math.max(2, Math.round(3.5 * root.unit))
      amplitude: lineWidth * 0.5
      color: root.displayAccent
      radius: haloRadius
      startAngle: -90
      fullAngle: 360
      value: 1
      frequency: 8
      amplitudeMultiplier: root.selected >= 0 ? 0.45 : 0
      opacity: root.selected >= 0 ? 0.9 : 0.28
      running: visible && root.visible && amplitudeMultiplier > 0.01
      period: 2400

      Behavior on opacity { Anim { type: "fastEffects" } }
      Behavior on amplitudeMultiplier { Anim { type: "effects" } }
      Behavior on color { CAnim {} }
    }

    Loader {
      anchors.fill: parent
      active: true
      sourceComponent: root.mascotPath === ""
        ? barLogoComp
        : (/\.(gif|webp|apng)(\?.*)?$/i.test(root.mascotPath) ? animatedMascotComp : staticMascotComp)
    }

    Component {
      id: barLogoComp
      Item {
        anchors.fill: parent
        LogoIcon {
          anchors.centerIn: parent
          value: root.logoIcon
          size: mascotSlot.width * 0.62
          colour: root.displayAccent
        }
      }
    }

    Component {
      id: animatedMascotComp
      AnimatedImage {
        anchors.fill: parent
        source: root.resolvedAssetUrl(root.mascotPath, root.mascotRevision)
        cache: false
        asynchronous: true
        fillMode: AnimatedImage.PreserveAspectFit
        smooth: true
        playing: visible
        speed: root.mascotSpeed
      }
    }

    Component {
      id: staticMascotComp
      Image {
        anchors.fill: parent
        source: root.resolvedAssetUrl(root.mascotPath, root.mascotRevision)
        sourceSize: Qt.size(Math.max(1, Math.round(width * 2)), Math.max(1, Math.round(height * 2)))
        cache: false
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
      }
    }
  }

  // Stationary power handle anchored to the corner/button outside the dial transform.
  Item {
    x: root.centerX - 27 * root.handleScale
    y: root.centerY - 27 * root.handleScale
    width: 54
    height: 54
    scale: root.handleScale
    transformOrigin: Item.TopLeft

    MShape {
      anchors.fill: parent
      implicitSize: 54
      scale: 0.5 + root.handleMorph * 0.5
      opacity: Math.max(0, Math.min(1, root.handleMorph))
      transformOrigin: Item.Center
      color: root.displayAccent
      shape: root.action ? root.action.shape : "flower"
      morphDuration: Tk.durations.fastSpatial
      morphCurve: Tk.curves.fastSpatial
    }

    MIcon {
      anchors.centerIn: parent
      text: "power_settings_new"
      font: root.normalPowerFont
      color: root.normalPowerColour
      renderType: Text.NativeRendering
      scale: 1 / root.handleScale
      transformOrigin: Item.Center
      visible: root.powerAnchored
      opacity: Math.max(0, 1 - root.handleMorph * 2.5)
    }

    TextMetrics {
      id: glyphMetrics
      font: materialGlyph.font
      text: materialGlyph.text
    }

    MIcon {
      id: materialGlyph
      readonly property real opticalYOffset: root.action && root.action.id === "reboot" ? 2.5 : 0

      x: (parent.width - glyphMetrics.tightBoundingRect.width) / 2 - glyphMetrics.tightBoundingRect.x
      y: (parent.height - glyphMetrics.tightBoundingRect.height) / 2 - glyphMetrics.tightBoundingRect.y - baselineOffset + opticalYOffset
      text: root.action ? root.action.icon : "power_settings_new"
      fill: root.action ? 1 : 0
      font.pointSize: 21.75
      axes: ({ "FILL": root.action ? 1 : 0, "GRAD": Colours.light ? 0 : -25, "opsz": 29 })
      color: root.displayForeground
      transform: Scale {
        origin.x: glyphMetrics.tightBoundingRect.x + glyphMetrics.tightBoundingRect.width / 2
        origin.y: materialGlyph.baselineOffset + glyphMetrics.tightBoundingRect.y + glyphMetrics.tightBoundingRect.height / 2 - materialGlyph.opticalYOffset
        xScale: 0.7 + root.handleMorph * 0.3
        yScale: xScale
      }
      renderType: Text.CurveRendering
      opacity: Math.max(0, (root.handleMorph - 0.35) / 0.65)
    }
  }

  MouseArea {
    property bool entering: false

    anchors.fill: parent
    enabled: root.trackingPointer
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true
    preventStealing: true
    cursorShape: root.dragging || root.selected >= 0 || Math.hypot(mouseX - root.centerX, mouseY - root.centerY) < 64 * root.unit ? Qt.PointingHandCursor : Qt.ArrowCursor

    onEntered: {
      entering = true
      Qt.callLater(() => entering = false)
      if (root.acceptingInput || !root.pointerInitialized)
        root.updatePointer(mouseX, mouseY)
    }
    onExited: {
      if (root.acceptingInput && !root.dragging)
        root.clearSelection()
    }
    onPressed: mouse => {
      if (!root.acceptingInput) return
      if (mouse.button === Qt.RightButton) {
        root.dragging = false
        root.pressedOnCenter = false
        root.dismissed()
        return
      }
      const dx = mouse.x - root.centerX
      const dy = mouse.y - root.centerY
      root.updatePointer(mouse.x, mouse.y)
      const inCenter = Math.hypot(dx, dy) < 64 * root.unit
      root.pressedOnCenter = inCenter && root.selected < 0
      root.dragging = root.selected >= 0 || inCenter
      if (!root.dragging) root.dismissed()
    }
    onPositionChanged: mouse => {
      if (!entering) root.updatePointer(mouse.x, mouse.y)
    }
    onReleased: mouse => {
      if (!root.acceptingInput) {
        root.dragging = false
        root.pressedOnCenter = false
        return
      }
      if (!root.dragging) return
      root.updatePointer(mouse.x, mouse.y)
      const closeFromCenter = root.pressedOnCenter && root.selected < 0
      root.pressedOnCenter = false
      root.dragging = false
      if (closeFromCenter) {
        root.dismissed()
        return
      }
      root.activate()
    }
    onCanceled: {
      root.dragging = false
      root.pressedOnCenter = false
      if (root.acceptingInput) root.selected = -1
    }
    onWheel: wheel => {
      wheel.accepted = true
      if (!root.acceptingInput) return
      const delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x
      if (delta === 0) return
      if ((root.wheelAccum > 0 && delta < 0) || (root.wheelAccum < 0 && delta > 0))
        root.wheelAccum = 0
      root.wheelAccum += delta
      wheelResetTimer.restart()
      if (Math.abs(root.wheelAccum) >= 90) {
        const dir = (root.wheelAccum > 0 ? -1 : 1) * (root.flipDialY ? -1 : 1)
        root.wheelAccum = 0
        root.step(dir)
      }
    }
  }

  Keys.onEscapePressed: {
    root.dragging = false
    root.pressedOnCenter = false
    root.dismissed()
  }
  // A held key must never count as the second press.
  Keys.onReturnPressed: event => { if (root.acceptingInput && !event.isAutoRepeat) root.activate() }
  Keys.onEnterPressed: event => { if (root.acceptingInput && !event.isAutoRepeat) root.activate() }
  Keys.onPressed: event => {
    if (event.key === Qt.Key_Space && root.acceptingInput) {
      if (!event.isAutoRepeat) root.activate()
      event.accepted = true
    } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9 && root.acceptingInput) {
      const idx = event.key - Qt.Key_1
      if (idx < root.actions.length) {
        root.selected = idx
        root.angle = root.actions[idx].angle
        event.accepted = true
      }
    } else if (root.acceptingInput && [Qt.Key_Right, Qt.Key_Down, Qt.Key_Tab, Qt.Key_J, Qt.Key_L].indexOf(event.key) >= 0) {
      root.step(1)
      event.accepted = true
    } else if (root.acceptingInput && [Qt.Key_Left, Qt.Key_Up, Qt.Key_Backtab, Qt.Key_K, Qt.Key_H].indexOf(event.key) >= 0) {
      root.step(-1)
      event.accepted = true
    }
  }
}
