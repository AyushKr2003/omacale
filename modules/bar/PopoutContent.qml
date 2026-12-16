import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Networking
import "../.."

// Contents of the bar popouts (network, Wi-Fi password, bluetooth, battery,
// keyboard layouts, lock status, tray menus, active-window preview, and the
// window info panel it detaches into). Sized by the current page.
Item {
  id: root

  property var host
  property string name: ""
  property var trayItem: null
  property string appGroup: ""
  property var appMenuItem: null
  property var screen: null
  // Whether the popout is showing (it keeps its last page loaded after).
  property bool open: false
  // The network the Wi-Fi password page asks for (ScreenScope keeps it).
  property string passwordSsid: ""
  signal closeRequested()
  signal appActivated()
  // A page moving the popout on to another one (Caelestia sets
  // popouts.currentName): network -> wirelesspassword -> network.
  signal switchRequested(string name, string arg)
  // Tab / Shift+Tab: the next or previous status popout (ScreenScope).
  signal tabRequested(int direction)

  // Caelestia bar/popouts/Content.qml: each page is its own loader, centred
  // in the (animating) popout. Switching fades the old page out
  // (DefaultEffects) and unloads it, and fades the new one in (SlowEffects),
  // while the popout resizes around them.
  readonly property var pages: ({
    appgroup: appgroup, appmenu: appmenu, network: network, wirelesspassword: wirelesspassword, bluetooth: bluetooth, battery: battery, audio: audio,
    kblayout: kblayout, lockstatus: lockstatus, update: update, traymenu: traymenu, activewindow: activewindow, winfo: winfo
  })
  Component {
    id: appmenu
    AppsMenu {
      appItem: root.appMenuItem
      host: root.host
      onCloseRequested: root.closeRequested()
      onAppActivated: root.appActivated()
      onGroupRequested: id => root.switchRequested("appgroup", id)
    }
  }
  Component {
    id: appgroup
    AppsGroup {
      groupId: root.appGroup
      host: root.host
      screen: root.screen
      onCloseRequested: root.closeRequested()
      onAppActivated: root.appActivated()
    }
  }
  property Loader activeLoader: loaderA
  readonly property Item current: activeLoader ? activeLoader.item : null
  // The loader's implicit size, not the page's: like Caelestia's Popout
  // loaders, a page given a fixed `width` (a ColumnLayout overrides any
  // implicitWidth assigned to it with its content's) sizes the popout by it.
  implicitWidth: activeLoader ? activeLoader.implicitWidth : 0
  implicitHeight: activeLoader ? activeLoader.implicitHeight : 0
  function showPage(n) {
    if (activeLoader.page === n) { activeLoader.show(n, false); return }
    const morph = Morph.enabled && settledOpen
    const next = activeLoader === loaderA ? loaderB : loaderA
    activeLoader.hide(morph)
    next.show(n, morph)
    activeLoader = next
  }
  // Morph motion (core/Morph.qml): a switch while the popout is open drops
  // the old page at once and the new one rises in, as Serpantinum's
  // executeSwitch (StackView.Immediate, then the page's introAnim), while
  // ScreenScope reshapes the popout on Morph's curve. True a turn after
  // opening, so the page the popout opens on isn't taken for a switch.
  property bool settledOpen: false
  onNameChanged: showPage(name)
  Component.onCompleted: { showPage(name); syncScan() }

  // Quickshell.Networking lists only saved networks while the scanner is
  // off, so the network popout scans while it is open -- Caelestia's
  // `nmcli d w` rescans too once the cache is 30s old. The password page
  // keeps the scan: its network has to stay in the list to connect to it.
  // holdScan, not hold: the link-detail poll is the settings page's.
  readonly property bool wantScan: open && (name === "network" || name === "wirelesspassword")
  property bool scanHeld: false
  function syncScan() { if (wantScan !== scanHeld) { scanHeld = wantScan; NetService.holdScan(wantScan) } }
  onWantScanChanged: syncScan()
  Component.onDestruction: if (scanHeld) NetService.holdScan(false)

  // ------------------------------------------------------- keyboard
  //
  // No Caelestia original: its popouts are pointer-only. Opened from the
  // keyboard (ScreenScope.popoutKeys), a popout is driven with Omarchy's
  // panel keys (KeyNav). The cursor is one of the page's controls -- every
  // item with `navTarget` (StateLayer, MSwitch, MSlider) -- found by walking
  // the page in reading order on each key, so a list rebuilt under it
  // (networks, devices) loses nothing but the highlight. Pages add their own
  // keys with navText(t), and a row its own `x` with navDelete().
  property bool keyMode: false
  property Item cursor: null
  property int cursorIndex: -1

  // A scroll view's controls (the network and bluetooth lists) are one
  // block in the order, read in their content's order and placed where the
  // view sits, so rows scrolled out of sight come before what follows the
  // list (Rescan, Settings), not wherever their off-screen position falls.
  function navTargets() {
    const pos = (t, ref) => t.mapToItem(ref, t.width / 2, t.height / 2)
    const byPos = (a, b) => Math.abs(a.p.y - b.p.y) > 4 ? a.p.y - b.p.y : a.p.x - b.p.x
    const collect = (item, out, ref) => {
      if (!item || !item.visible) return
      if (item.navTarget === true && item.width > 0 && item.height > 0) { out.push({ t: item, p: pos(item, ref) }); return }
      if (item !== current && item.contentItem && item.contentY !== undefined) {
        const inner = []
        for (let i = 0; i < item.contentItem.children.length; i++) collect(item.contentItem.children[i], inner, item.contentItem)
        if (!inner.length) return
        inner.sort(byPos)
        const top = item.mapToItem(ref, item.width / 2, 0)
        inner.forEach((e, i) => out.push({ t: e.t, p: top, sub: i }))
        return
      }
      for (let i = 0; i < item.children.length; i++) collect(item.children[i], out, ref)
    }
    const out = []
    collect(current, out, root)
    return out.sort((a, b) => {
      if (a.sub !== undefined && b.sub !== undefined && a.p === b.p) return a.sub - b.sub
      return byPos(a, b)
    }).map(e => e.t)
  }
  // Scroll the view holding the cursor so its control is in sight.
  function reveal(t) {
    for (let p = t ? t.parent : null; p && p !== root; p = p.parent) {
      if (!(p.contentItem && p.contentY !== undefined && p.interactive !== undefined)) continue
      const r = t.mapToItem(p.contentItem, 0, 0)
      const maxY = Math.max(0, p.contentHeight - p.height)
      let y = p.contentY
      if (r.y < y) y = r.y
      else if (r.y + t.height > y + p.height) y = r.y + t.height - p.height
      p.contentY = Math.max(0, Math.min(maxY, y))
      return
    }
  }
  function setCursor(t) {
    if (cursor && cursor !== t) cursor.focused = false
    cursor = t
    if (t) { t.focused = root.keyMode; if (root.keyMode) reveal(t) }
  }
  // The control under the cursor was destroyed (a network or device list
  // rebuilt): put the cursor back on whatever now sits at its place.
  onCursorChanged: if (!cursor && keyMode && cursorIndex >= 0) cursorRestore.restart()
  Timer {
    id: cursorRestore
    interval: 30
    onTriggered: {
      if (root.cursor || !root.keyMode || root.cursorIndex < 0) return
      const ts = root.navTargets()
      if (ts.length) root.setCursor(ts[Math.min(root.cursorIndex, ts.length - 1)])
    }
  }
  function resetCursor() {
    cursorIndex = -1
    setCursor(null)
    seekTries = 0
    if (keyMode) cursorSeek.restart()
    else cursorSeek.stop()
  }
  // The page's controls only count once they are visible, which is a few
  // frames into the popout's entry; land the cursor on the first as soon as
  // there is one.
  property int seekTries: 0
  Timer {
    id: cursorSeek
    interval: 50
    repeat: true
    onTriggered: {
      if (root.cursor || ++root.seekTries > 10 || !root.keyMode) { stop(); return }
      if (root.navTargets().length) { root.step(1); stop() }
    }
  }
  function step(d) {
    const ts = navTargets()
    if (!ts.length) { setCursor(null); return }
    let i = cursor ? ts.indexOf(cursor) : -1
    if (i < 0) i = cursorIndex < 0 ? (d > 0 ? -1 : 0) : Math.min(cursorIndex, ts.length) - (d > 0 ? 1 : 0)
    i = Math.max(0, Math.min(ts.length - 1, i + d))
    cursorIndex = i
    setCursor(ts[i])
  }
  function nearest(item, name) {
    for (let p = item; p && p !== root; p = p.parent)
      if (typeof p[name] === "function") return p
    return null
  }
  onKeyModeChanged: resetCursor()
  onCurrentChanged: resetCursor()
  onOpenChanged: {
    if (!open) { setCursor(null); settledOpen = false }
    else {
      if (activeLoader && !Morph.enabled) activeLoader.replay()
      Qt.callLater(() => root.settledOpen = root.open)
    }
  }

  KeyNav {
    id: keyNav
    // The password card types into its own field.
    blocked: root.name === "wirelesspassword"
    onMoveRequested: (dx, dy) => {
      if (dx !== 0 && root.cursor && typeof root.cursor.navAdjust === "function") root.cursor.navAdjust(dx)
      else if (dx !== 0 && root.current && typeof root.current.navHorizontal === "function" && root.current.navHorizontal(dx)) return
      else root.step(dx + dy > 0 ? 1 : -1)
    }
    onActivateRequested: {
      if (!root.cursor) root.step(1)
      else root.cursor.navActivate()
    }
    onCloseRequested: root.closeRequested()
    onTabRequested: d => root.tabRequested(d)
    onDeleteRequested: {
      const row = root.nearest(root.cursor, "navDelete")
      if (row) row.navDelete()
    }
    onTextKey: t => { if (root.current && typeof root.current.navText === "function") root.current.navText(t) }
  }
  Keys.onPressed: e => keyNav.handle(e)

  PageLoader { id: loaderA }
  PageLoader { id: loaderB }

  component PageLoader: Loader {
    id: pl
    property string page: ""
    anchors.centerIn: parent
    sourceComponent: root.pages[page] || null
    opacity: 0
    // Morph's page intro: 0 coming in, 1 settled (identity).
    property real intro: 1
    // Caelestia PR #2149 popouts/Content.qml: a page grows out of the bar
    // side as it opens or is switched to (0.9 -> 1), and shrinks back out.
    property real grow: 1
    transform: [
      Scale {
        origin.x: Tk.barEdge === "left" ? 0 : Tk.barEdge === "right" ? pl.width : pl.width / 2
        origin.y: Tk.barEdge === "top" ? 0 : Tk.barEdge === "bottom" ? pl.height : pl.height / 2
        xScale: pl.grow
        yScale: pl.grow
      },
      Scale {
        origin.x: pl.width / 2
        origin.y: pl.height / 2
        xScale: Morph.scaleFrom + (1 - Morph.scaleFrom) * pl.intro
        yScale: Morph.scaleFrom + (1 - Morph.scaleFrom) * pl.intro
      },
      Translate { y: Morph.rise * (1 - pl.intro) }
    ]
    function show(n, morph) {
      fadeOut.stop()
      page = n
      if (morph) {
        fadeIn.stop()
        growIn.stop(); growOut.stop(); grow = 1
        intro = 0
        opacity = 0
        introAnim.restart()
      } else {
        if (!introAnim.running) intro = 1
        if (opacity < 1) replay()
        fadeIn.restart()
      }
    }
    function replay() { growOut.stop(); grow = 0.9; growIn.restart() }
    function hide(morph) {
      fadeIn.stop()
      if (morph) {
        introAnim.stop()
        fadeOut.stop()
        growIn.stop(); growOut.stop(); grow = 1
        opacity = 0
        intro = 1
        page = ""
      } else { growIn.stop(); growOut.restart(); fadeOut.restart() }
    }
    Anim { id: growIn; target: pl; property: "grow"; to: 1 }
    Anim { id: growOut; target: pl; property: "grow"; to: 0.9; type: "fastSpatial" }
    Anim { id: fadeIn; target: pl; property: "opacity"; to: 1; type: "slowEffects" }
    ParallelAnimation {
      id: introAnim
      NumberAnimation { target: pl; property: "intro"; to: 1; duration: Morph.introIn; easing.type: Easing.OutExpo }
      NumberAnimation { target: pl; property: "opacity"; to: 1; duration: Morph.introIn; easing.type: Easing.OutExpo }
    }
    SequentialAnimation {
      id: fadeOut
      Anim { target: pl; property: "opacity"; to: 0; type: "effects" }
      ScriptAction { script: pl.page = "" }
    }
  }

  component Heading: MText {
    Layout.topMargin: Tk.padding.medium
    font.pointSize: Tk.body.medium
    weight: Font.Medium
  }
  component Sub: MText {
    Layout.topMargin: Tk.spacing.small
    color: Colours.m3onSurfaceVariant
  }
  // Caelestia's popout footer: a full-width IconTextButton in primaryContainer
  // with extraSmall vertical padding.
  component WideButton: Rectangle {
    id: wb
    property string icon
    property string label
    signal clicked()
    Layout.fillWidth: true
    Layout.topMargin: Tk.spacing.medium
    implicitHeight: wbRow.implicitHeight + Tk.padding.extraSmall * 2
    radius: wbState.pressed ? Tk.rounding.small : height / 2
    color: Colours.m3primaryContainer
    Behavior on radius { Anim { type: "effects" } }
    StateLayer { id: wbState; color: Colours.m3onPrimaryContainer; onClicked: wb.clicked() }
    RowLayout {
      id: wbRow
      anchors.centerIn: parent
      spacing: Tk.spacing.small
      MIcon { text: wb.icon; size: Math.round(Tk.body.small * 1.2); color: Colours.m3onPrimaryContainer }
      MText { Layout.topMargin: 1; text: wb.label; color: Colours.m3onPrimaryContainer }
    }
  }

  // ------------------------------------------------------------ network
  // Caelestia PR #2149 popouts/Network.qml: a header card (icon, status,
  // switch), the networks as joined rows in a list that scrolls past 5, and
  // a Rescan / Settings button row.
  Component {
    id: network
    ColumnLayout {
      id: netCol
      width: Tk.sizes.networkWidth
      spacing: Tk.spacing.small
      // Caelestia Network.qml: a network that needs a password turns the
      // popout into the password page. 802.1X also needs an identity, which
      // only Settings › Network has a field for.
      function askPassword(net) {
        if (!net || NetService.passwordSsid !== net.name) return
        if (NetService.isEnterprise(net.security)) { root.host.toggle("settings", "network"); root.closeRequested() }
        else root.switchRequested("wirelesspassword", net.name)
      }
      // Set by a click on a secured network, and by a saved network whose
      // key NetworkManager rejects.
      Connections {
        target: NetService
        function onPasswordSsidChanged() { netCol.askPassword(NetService.networkFor(NetService.passwordSsid)) }
      }
      function navText(t) { if (t === "r") Sys.run("nmcli device wifi rescan") }
      // Caelestia Content.qml: an active ethernet link turns the whole
      // popout into the ethernet view (Network.qml `view`).
      readonly property bool ethView: Sys.ethernet
      // NetworkManager's own wired devices: unmanaged ones (container veths)
      // can't be connected from here.
      readonly property var wired: NetService.devices.filter(d => d.type === DeviceType.Wired && d.nmManaged)
        .sort((a, b) => (b.connected - a.connected) || String(a.name).localeCompare(String(b.name))).slice(0, 8)
      readonly property var activeWired: wired.find(d => d.connected) || null
      // Plugged in but not connected (its link_off was clicked, say): listed in
      // the wireless view too, since the ethernet view, the only place with its
      // connect button, goes away with the connection.
      readonly property var idleWired: wired.filter(d => !d.connected && d.hasLink)

      PopoutHeader {
        icon: {
          if (netCol.ethView) return "cable"
          if (!NetService.wifiEnabled) return "wifi_off"
          return Sys.ssid !== "" ? Sys.networkIcon(Sys.strength) : "wifi"
        }
        title: netCol.ethView ? "Ethernet" : "Wireless"
        subtitle: {
          if (netCol.ethView) {
            if (netCol.activeWired) return "Connected via " + netCol.activeWired.name
            return netCol.wired.length + (netCol.wired.length === 1 ? " device available" : " devices available")
          }
          if (!NetService.wifiEnabled) return "Off"
          return Sys.networks.length + (Sys.networks.length === 1 ? " network" : " networks")
        }
        active: netCol.ethView ? !!netCol.activeWired : NetService.wifiEnabled
        hasToggle: !netCol.ethView
        checked: NetService.wifiEnabled
        onToggled: c => NetService.setWifiEnabled(c)
      }

      ConnectionList {
        visible: !netCol.ethView
        showList: NetService.wifiEnabled
        placeholderIcon: NetService.wifiEnabled ? "wifi_find" : "signal_wifi_off"
        placeholderText: NetService.wifiEnabled ? "No networks found" : "Wi-Fi disabled"
        model: ScriptModel { values: netCol.ethView ? [] : Sys.networks.slice(0, 8) }
        delegate: ConnectionRow {
          id: ap
          required property int index
          required property var modelData
          readonly property var net: NetService.networkFor(modelData.ssid)
          // x: forget a saved network.
          function navDelete() { if (net && net.known) NetService.forget(net) }
          width: ListView.view.width
          first: index === 0
          last: index === ListView.view.count - 1
          active: modelData.active
          loading: NetService.busy && NetService.actionSsid === modelData.ssid
          icon: Sys.networkIcon(modelData.strength)
          title: modelData.ssid
          subtitle: modelData.active ? "Connected" : loading ? "Connecting..." : net && net.known ? "Saved" : modelData.secure ? "Secured" : "Open"
          IconButton {
            icon: ap.modelData.active ? "link_off" : "link"
            type: "text"
            disabled: ap.loading || !NetService.wifiEnabled
            label.animate: true
            onClicked: {
              if (!ap.net) return
              if (ap.modelData.active) { NetService.disconnect(ap.net); return }
              // Saved or open networks connect here; anything that needs a
              // password asks for it: activate() sets passwordSsid, which
              // netCol's Connections turns into the password page.
              NetService.activate(ap.net)
            }
          }
        }
      }

      ConnectionList {
        visible: netCol.ethView || netCol.idleWired.length > 0
        placeholderIcon: "lan"
        placeholderText: "No devices found"
        model: ScriptModel { values: netCol.ethView ? netCol.wired : netCol.idleWired }
        delegate: ConnectionRow {
          id: eth
          required property int index
          required property var modelData
          width: ListView.view.width
          first: index === 0
          last: index === ListView.view.count - 1
          active: modelData.connected
          icon: "cable"
          title: modelData.name || "Unknown"
          subtitle: modelData.connected ? "Connected" : "Disconnected"
          IconButton {
            icon: eth.modelData.connected ? "link_off" : "link"
            type: "text"
            label.animate: true
            onClicked: Quickshell.execDetached(["nmcli", "device", eth.modelData.connected ? "disconnect" : "connect", eth.modelData.name])
          }
        }
      }

      ButtonRow {
        Layout.fillWidth: true
        Layout.topMargin: Tk.spacing.extraSmall
        spacing: Tk.spacing.small
        IconTextButton {
          fillWidth: true
          visible: !netCol.ethView
          type: "tonal"
          shapeMorph: true
          disabled: !NetService.wifiEnabled
          icon: "wifi_find"
          text: "Rescan"
          onClicked: Sys.run("nmcli device wifi rescan")
        }
        IconTextButton {
          fillWidth: true
          type: "tonal"
          shapeMorph: true
          icon: "settings"
          text: "Settings"
          onClicked: { root.host.toggle("settings", "network"); root.closeRequested() }
        }
      }
    }
  }

  // --------------------------------------------------- wireless password
  // Caelestia bar/popouts/WirelessPassword.qml: a card asking for the key of
  // the network picked in the network popout. The field is Caelestia's own
  // FocusScope that draws one rounded dot per character (the password never
  // lives in a TextInput). The popout is held while this shows (ScreenScope
  // popoutHeld), so it has the keyboard and survives the pointer leaving.
  Component {
    id: wirelesspassword
    ColumnLayout {
      id: wp
      readonly property var net: NetService.networkFor(root.passwordSsid)
      readonly property bool connecting: NetService.actionKind === "connect" && NetService.actionSsid === root.passwordSsid
      // Set once Connect is pressed, so a failure or success from before the
      // page opened isn't taken for this attempt's.
      property bool submitted: false
      property bool hasError: false
      property string buffer: ""
      property bool shown: false

      function close() {
        buffer = ""
        submitted = false
        // Clear the pending prompt, so clicking the network again asks again.
        if (NetService.passwordSsid === root.passwordSsid) NetService.passwordSsid = ""
        root.switchRequested("network", "")
      }
      function connect() {
        if (!net || connecting || buffer.length === 0) return
        hasError = false
        submitted = true
        NetService.connectWithPsk(net, buffer)
      }

      spacing: Tk.spacing.medium
      width: Tk.px(400)
      height: card.implicitHeight + Tk.padding.extraLargeIncreased
      Component.onCompleted: { shown = true; focusTimer.start() }
      // Caelestia's focusTimer: the surface only takes the keyboard once the
      // layer has been given OnDemand focus, a frame or two after opening.
      Timer { id: focusTimer; interval: 150; onTriggered: field.forceActiveFocus() }

      Connections {
        target: NetService
        function onFailureReasonChanged() {
          if (!wp.submitted || NetService.failureSsid !== root.passwordSsid || !NetService.failureReason) return
          wp.submitted = false
          wp.hasError = true
          wp.buffer = ""
        }
      }
      readonly property bool connected: !!net && net.connected
      onConnectedChanged: if (connected && submitted) successTimer.start()
      // Caelestia connectionSuccessTimer: give the list a moment to update.
      Timer { id: successTimer; interval: 500; onTriggered: if (wp.connected) wp.close() }

      Rectangle {
        id: card
        Layout.fillWidth: true
        Layout.preferredWidth: Tk.px(400)
        implicitHeight: content.implicitHeight + Tk.padding.extraLargeIncreased
        radius: Tk.rounding.large
        color: Colours.m3surfaceContainer
        opacity: wp.shown ? 1 : 0
        scale: wp.shown ? 1 : 0.7
        Behavior on opacity { Anim { type: "effects" } }
        Behavior on scale { Anim {} }

        ColumnLayout {
          id: content
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.margins: Tk.padding.large
          spacing: Tk.spacing.medium

          MIcon {
            Layout.alignment: Qt.AlignHCenter
            text: "lock"
            size: Tk.iconSize.extraLarge * 2
          }
          MText {
            Layout.alignment: Qt.AlignHCenter
            text: "Enter password"
            font.pointSize: Tk.body.large
            weight: Font.Medium
          }
          MText {
            Layout.alignment: Qt.AlignHCenter
            text: root.passwordSsid ? "Network: " + root.passwordSsid : "Unknown network"
            color: Colours.m3outline
            font.pointSize: Tk.body.small
          }
          MText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Tk.spacing.small
            Layout.maximumWidth: parent.width - Tk.padding.extraLargeIncreased
            visible: wp.connecting || wp.hasError
            text: wp.hasError ? "Connection failed. Please check your password and try again." : wp.connecting ? "Connecting..." : ""
            color: wp.hasError ? Colours.m3error : Colours.m3onSurfaceVariant
            font.pointSize: Tk.body.small
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
          }

          FocusScope {
            id: field
            Layout.topMargin: Tk.spacing.largeIncreased
            Layout.fillWidth: true
            implicitHeight: Math.max(Tk.px(48), dots.implicitHeight + Tk.padding.medium * 2)
            focus: true
            activeFocusOnTab: true

            Keys.onPressed: e => {
              if (e.key === Qt.Key_Escape) { wp.close(); e.accepted = true; return }
              if (wp.hasError && e.text && e.text.length > 0) wp.hasError = false
              if (e.key === Qt.Key_Enter || e.key === Qt.Key_Return) { wp.connect(); e.accepted = true }
              else if (e.key === Qt.Key_Backspace) {
                wp.buffer = (e.modifiers & Qt.ControlModifier) ? "" : wp.buffer.slice(0, -1)
                e.accepted = true
              }
              else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) e.accepted = false
              else if (e.text && e.text.length > 0 && e.text.charCodeAt(0) >= 32) { wp.buffer += e.text; e.accepted = true }
            }

            Rectangle {
              anchors.fill: parent
              radius: Tk.rounding.large
              color: field.activeFocus ? Qt.lighter(Colours.m3surfaceContainer, 1.05) : Colours.m3surfaceContainer
              border.width: field.activeFocus || wp.hasError ? 4 : 1
              border.color: wp.hasError ? Colours.m3error : field.activeFocus ? Colours.m3primary : Colours.m3outline
              Behavior on border.color { CAnim {} }
              Behavior on border.width { Anim { type: "effects" } }
              Behavior on color { CAnim {} }
            }
            StateLayer {
              showHoverBackground: false
              cursorShape: Qt.IBeamCursor
              radius: Tk.rounding.large
              onClicked: field.forceActiveFocus()
            }
            MText {
              anchors.centerIn: parent
              text: "Password"
              color: Colours.m3outline
              font.family: Tk.mono
              font.pointSize: Tk.body.medium
              opacity: wp.buffer ? 0 : 1
              Behavior on opacity { Anim { type: "effects" } }
            }
            ListView {
              id: dots
              anchors.centerIn: parent
              implicitWidth: count * (implicitHeight + spacing) - spacing
              implicitHeight: Tk.body.medium
              orientation: Qt.Horizontal
              spacing: Tk.spacing.extraSmall
              interactive: false
              Behavior on implicitWidth { Anim {} }
              model: ScriptModel { values: wp.buffer.split("") }
              delegate: Rectangle {
                id: ch
                implicitWidth: implicitHeight
                implicitHeight: dots.implicitHeight
                color: Colours.m3onSurface
                radius: Tk.rounding.medium / 2
                opacity: 0
                scale: 0
                Component.onCompleted: { opacity = 1; scale = 1 }
                Behavior on opacity { Anim { type: "effects" } }
                Behavior on scale { Anim { type: "fastSpatial" } }
                ListView.onRemove: removeAnim.start()
                SequentialAnimation {
                  id: removeAnim
                  PropertyAction { target: ch; property: "ListView.delayRemove"; value: true }
                  ParallelAnimation {
                    Anim { type: "effects"; target: ch; property: "opacity"; to: 0 }
                    Anim { target: ch; property: "scale"; to: 0.5 }
                  }
                  PropertyAction { target: ch; property: "ListView.delayRemove"; value: false }
                }
              }
            }
          }

          RowLayout {
            Layout.topMargin: Tk.spacing.medium
            Layout.fillWidth: true
            spacing: Tk.spacing.medium
            IconTextButton {
              Layout.fillWidth: true
              Layout.minimumHeight: Tk.body.medium + Tk.padding.medium * 2
              type: "tonal"
              text: "Cancel"
              onClicked: wp.close()
            }
            IconTextButton {
              Layout.fillWidth: true
              Layout.minimumHeight: Tk.body.medium + Tk.padding.medium * 2
              type: "filled"
              text: wp.connecting ? "Connecting..." : "Connect"
              // Caelestia's `enabled: false`: it stays primary, it just
              // doesn't take clicks.
              enabled: wp.buffer.length > 0 && !wp.connecting
              onClicked: wp.connect()
            }
          }
        }
      }
    }
  }

  // -------------------------------------------------------------- audio
  Component {
    id: audio
    ColumnLayout {
      width: Tk.sizes.audioWidth
      spacing: Tk.spacing.medium
      readonly property var sink: Pipewire.defaultAudioSink
      readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
      function navText(t) { if (t === "m" && sink && sink.audio) sink.audio.muted = !sink.audio.muted }
      PwObjectTracker { objects: [sink] }
      component Radio: RowLayout {
        id: rb
        property string label
        property bool checked
        signal clicked()
        Layout.fillWidth: true
        spacing: Tk.spacing.medium
        Rectangle {
          width: Tk.px(20); height: Tk.px(20); radius: width / 2
          color: "transparent"
          border.width: 2
          border.color: rb.checked ? Colours.m3primary : Colours.m3onSurfaceVariant
          Behavior on border.color { CAnim {} }
          Rectangle { anchors.centerIn: parent; width: Tk.px(8); height: Tk.px(8); radius: width / 2; color: Colours.m3primary; opacity: rb.checked ? 1 : 0; Behavior on opacity { Anim { type: "effects" } } }
          Item { anchors.fill: parent; anchors.margins: -Tk.padding.small; property real radius: width / 2
            StateLayer { color: rb.checked ? Colours.m3onSurface : Colours.m3primary; onClicked: rb.clicked() } }
        }
        // A RadioButton: the label selects too, not only the circle.
        MText { Layout.fillWidth: true; text: rb.label; elide: Text.ElideRight; TapHandler { onTapped: rb.clicked() } }
      }
      Heading { text: "Output device" }
      Repeater {
        model: parent.nodes.filter(n => n.isSink)
        Radio { required property var modelData; label: modelData.description || modelData.name; checked: Pipewire.defaultAudioSink === modelData; onClicked: Pipewire.preferredDefaultAudioSink = modelData }
      }
      Heading { text: "Input device" }
      Repeater {
        model: parent.nodes.filter(n => !n.isSink)
        Radio { required property var modelData; label: modelData.description || modelData.name; checked: Pipewire.defaultAudioSource === modelData; onClicked: Pipewire.preferredDefaultAudioSource = modelData }
      }
      Heading { text: sink && sink.audio ? (sink.audio.muted ? "Volume (muted)" : "Volume (" + Math.round(sink.audio.volume * 100) + "%)") : "Volume" }
      MSlider {
        Layout.fillWidth: true
        implicitHeight: Tk.padding.medium * 3
        value: sink && sink.audio ? sink.audio.volume : 0
        onMoved: v => { if (sink && sink.audio) { sink.audio.muted = false; sink.audio.volume = v } }
        // Caelestia wraps the slider in a wheel area: a step per notch.
        WheelHandler {
          acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
          onWheel: e => Quickshell.execDetached(["omarchy-audio-output-volume", (e.angleDelta.y > 0 ? "+" : "-") + Config.o.services.volumeStep])
        }
      }
      // Caelestia pads the audio popout by padding.medium below its layout.
      WideButton { Layout.bottomMargin: Tk.padding.medium; icon: "settings"; label: "Open settings"; onClicked: { root.host.toggle("settings", "audio"); root.closeRequested() } }
    }
  }

  // ---------------------------------------------------------- bluetooth
  // Caelestia PR #2149 popouts/Bluetooth.qml, same shape as the network one.
  Component {
    id: bluetooth
    ColumnLayout {
      id: btCol
      width: Tk.sizes.bluetoothWidth
      spacing: Tk.spacing.small
      readonly property var adapter: Bluetooth.defaultAdapter
      readonly property bool adapterEnabled: adapter ? adapter.enabled : false
      readonly property var devs: Bluetooth.devices.values
      readonly property int conn: devs.filter(d => d.connected).length

      PopoutHeader {
        icon: !btCol.adapterEnabled ? "bluetooth_disabled" : btCol.conn > 0 ? "bluetooth_connected" : "bluetooth"
        title: "Bluetooth"
        subtitle: !btCol.adapterEnabled ? "Off"
          : btCol.conn > 0 ? btCol.conn + " connected"
          : btCol.devs.length + (btCol.devs.length === 1 ? " device" : " devices")
        active: btCol.adapterEnabled
        hasToggle: true
        checked: btCol.adapterEnabled
        onToggled: c => { if (btCol.adapter) btCol.adapter.enabled = c }
      }

      ConnectionList {
        showList: btCol.adapterEnabled
        placeholderIcon: btCol.adapterEnabled ? "bluetooth_searching" : "bluetooth_disabled"
        placeholderText: btCol.adapterEnabled ? "No devices found" : "Bluetooth disabled"
        model: ScriptModel {
          values: [...Bluetooth.devices.values].sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)).slice(0, 5)
        }
        delegate: ConnectionRow {
          id: dev
          required property int index
          required property var modelData
          readonly property bool connecting: modelData.state === BluetoothDeviceState.Connecting
          readonly property bool disconnecting: modelData.state === BluetoothDeviceState.Disconnecting
          // x: forget the device.
          function navDelete() { dev.modelData.forget() }
          width: ListView.view.width
          first: index === 0
          last: index === ListView.view.count - 1
          active: modelData.state === BluetoothDeviceState.Connected
          loading: connecting || disconnecting
          warning: modelData.connected && modelData.batteryAvailable && modelData.battery < 0.2
          icon: Sys.bluetoothIcon(modelData.icon)
          title: modelData.name
          subtitle: {
            if (connecting) return "Connecting..."
            if (disconnecting) return "Disconnecting..."
            if (modelData.connected) return modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "% battery" : "Connected"
            return modelData.paired ? "Paired" : "Not paired"
          }
          IconButton {
            icon: dev.modelData.connected ? "link_off" : "link"
            type: "text"
            disabled: dev.loading
            label.animate: true
            onClicked: dev.modelData.connected = !dev.modelData.connected
          }
          // Caelestia Bluetooth.qml: a bonded device gets a delete button.
          Loader {
            active: dev.modelData.bonded
            visible: active
            sourceComponent: IconButton {
              icon: "delete"
              type: "text"
              onClicked: dev.modelData.forget()
            }
          }
        }
      }

      ButtonRow {
        Layout.fillWidth: true
        Layout.topMargin: Tk.spacing.extraSmall
        spacing: Tk.spacing.small
        IconTextButton {
          fillWidth: true
          type: "tonal"
          shapeMorph: true
          checked: btCol.adapter ? btCol.adapter.discovering : false
          disabled: !btCol.adapterEnabled
          icon: "bluetooth_searching"
          text: "Discover"
          onClicked: { if (btCol.adapter) btCol.adapter.discovering = !btCol.adapter.discovering }
        }
        IconTextButton {
          fillWidth: true
          type: "tonal"
          shapeMorph: true
          icon: "settings"
          text: "Settings"
          onClicked: { root.host.toggle("settings", "bluetooth"); root.closeRequested() }
        }
      }
    }
  }

  // ------------------------------------------------------------ battery
  // Caelestia PR #2149 popouts/Battery.qml: the dashboard's battery tank as a
  // card that fills up as the popout opens, the power profiles as a connected
  // button group (the selected one opens to show its name), and the
  // degraded-performance warning as a card that animates in and out.
  Component {
    id: battery
    ColumnLayout {
      id: bat
      readonly property var dev: UPower.displayDevice
      readonly property bool charging: dev ? [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(dev.state) : false
      function fmt(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s / 3600) % 24, m = Math.floor(s / 60) % 60
        const c = []
        if (d) c.push(d + (d === 1 ? " day" : " days"))
        if (h) c.push(h + (h === 1 ? " hour" : " hours"))
        if (m) c.push(m + (m === 1 ? " min" : " mins"))
        return c.join(", ")
      }
      function profileName(p) {
        return p === PowerProfile.PowerSaver ? "Power saver" : p === PowerProfile.Performance ? "Performance" : "Balanced"
      }
      width: Tk.sizes.batteryWidth
      spacing: Tk.spacing.small

      Loader {
        Layout.fillWidth: true
        active: bat.dev && bat.dev.isLaptopBattery
        visible: active
        sourceComponent: batteryCard
      }
      Loader {
        Layout.fillWidth: true
        active: !bat.dev || !bat.dev.isLaptopBattery
        visible: active
        sourceComponent: Rectangle {
          implicitHeight: noBattLayout.implicitHeight + Tk.padding.large * 2
          radius: Tk.rounding.extraLarge
          color: Colours.m3surfaceContainer
          RowLayout {
            id: noBattLayout
            anchors.fill: parent
            anchors.margins: Tk.padding.large
            spacing: Tk.spacing.medium
            Rectangle {
              implicitHeight: noBattIcon.implicitHeight + Tk.padding.small * 2
              implicitWidth: implicitHeight
              radius: height / 2
              color: Colours.m3secondaryContainer
              MIcon { id: noBattIcon; anchors.centerIn: parent; text: "power"; size: Tk.iconSize.medium; color: Colours.m3onSecondaryContainer }
            }
            MText {
              Layout.fillWidth: true
              text: "No battery detected"
              font.pointSize: Tk.title.small
              weight: Font.Medium
              wrapMode: Text.WordWrap
            }
          }
        }
      }

      Rectangle {
        id: profiles
        readonly property real innerWidth: width - Tk.padding.small * 2
        readonly property real inactiveWidth: saver.implicitHeight - Tk.padding.extraSmall
        Layout.fillWidth: true
        implicitHeight: profileRow.implicitHeight + Tk.padding.small * 2
        radius: Tk.rounding.extraLarge
        color: Colours.m3surfaceContainer

        Row {
          id: profileRow
          anchors.centerIn: parent
          spacing: Tk.spacing.extraSmall / 2
          Profile { id: saver; profile: PowerProfile.PowerSaver; icon: "energy_savings_leaf"; first: true }
          Profile { profile: PowerProfile.Balanced; icon: "balance" }
          Profile { profile: PowerProfile.Performance; icon: "rocket_launch"; last: true }
        }
      }

      Loader {
        id: degraded
        readonly property bool shown: PowerProfiles.degradationReason !== PerformanceDegradationReason.None
        Layout.fillWidth: true
        Layout.preferredHeight: shown ? implicitHeight : 0
        Layout.topMargin: shown ? 0 : -bat.spacing
        active: shown || opacity > 0
        opacity: shown ? 1 : 0
        clip: true
        sourceComponent: Rectangle {
          implicitHeight: degradedLayout.implicitHeight + Tk.padding.medium * 2
          radius: Tk.rounding.large
          color: Colours.m3errorContainer
          RowLayout {
            id: degradedLayout
            anchors.fill: parent
            anchors.margins: Tk.padding.medium
            anchors.leftMargin: Tk.padding.large
            spacing: Tk.spacing.medium
            MIcon { text: "warning"; size: Tk.iconSize.medium; color: Colours.m3onErrorContainer; fill: 1 }
            ColumnLayout {
              Layout.fillWidth: true
              spacing: 0
              MText {
                Layout.fillWidth: true
                text: "Performance degraded"
                color: Colours.m3onErrorContainer
                font.pointSize: Tk.title.small
                weight: Font.Medium
                wrapMode: Text.WordWrap
              }
              MText {
                Layout.fillWidth: true
                text: PowerProfiles.degradationReason === PerformanceDegradationReason.HighTemperature ? "The device is too hot"
                  : PowerProfiles.degradationReason === PerformanceDegradationReason.LapDetected ? "The device is on a lap"
                  : "Unknown reason"
                color: Colours.m3onErrorContainer
                font.pointSize: Tk.body.small
                wrapMode: Text.WordWrap
              }
            }
          }
        }
        Behavior on Layout.preferredHeight { Anim {} }
        Behavior on Layout.topMargin { Anim {} }
        Behavior on opacity { Anim { type: "effects" } }
      }

      Component {
        id: batteryCard
        ClippingRectangle {
          id: card
          // Starts empty so the fill sweeps in when the popout opens.
          property real animPerc: 0
          Component.onCompleted: animPerc = Qt.binding(() => bat.dev ? bat.dev.percentage : 0)
          implicitHeight: contents.implicitHeight + Tk.padding.large * 2 + Tk.spacing.largeIncreased
          radius: Tk.rounding.extraLarge
          color: Colours.m3secondaryContainer

          BatteryContents {
            id: contents
            anchors.fill: parent
            anchors.margins: Tk.padding.large
            accentColour: Colours.m3primary
            textColour: Colours.m3onSecondaryContainer
            subTextColour: Colours.m3onSurfaceVariant
          }
          ClippingRectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            implicitWidth: parent.width * card.animPerc
            color: Colours.m3secondary
            radius: Tk.rounding.extraSmall

            BatteryContents {
              x: Tk.padding.large
              y: Tk.padding.large
              width: card.width - Tk.padding.large * 2
              height: card.height - Tk.padding.large * 2
              accentColour: Colours.m3primaryContainer
              textColour: Colours.m3onSecondary
              subTextColour: Colours.m3secondaryContainer
            }
          }
          Behavior on animPerc { Anim { type: "slowSpatial" } }
        }
      }

      component BatteryContents: ColumnLayout {
        id: bc
        required property color accentColour
        required property color textColour
        required property color subTextColour
        spacing: 0

        RowLayout {
          Layout.fillWidth: true
          spacing: Tk.spacing.small
          MIcon {
            text: bat.dev ? Sys.batteryIcon(bat.dev.percentage, bat.charging) : "battery_unknown"
            size: Tk.iconSize.medium
            color: bc.accentColour
            fill: 1
          }
          MText {
            Layout.fillWidth: true
            text: "Battery"
            color: bc.textColour
            font.pointSize: Tk.title.small
            weight: Font.Medium
            elide: Text.ElideRight
          }
          // Power draw while discharging, charge rate while charging.
          Rectangle {
            id: powerChip
            readonly property real watts: bat.dev ? Math.abs(bat.dev.changeRate) : 0
            readonly property bool hasWatts: watts >= 0.05
            readonly property bool shown: hasWatts || bat.charging
            implicitWidth: powerRow.implicitWidth + Tk.padding.small * 2
            implicitHeight: powerRow.implicitHeight + Tk.padding.extraSmall
            radius: height / 2
            color: Qt.alpha(bc.accentColour, 0.15)
            scale: shown ? 1 : 0
            opacity: shown ? 1 : 0
            Row {
              id: powerRow
              anchors.centerIn: parent
              spacing: bat.charging && powerChip.hasWatts ? Tk.spacing.extraSmall / 2 : 0
              MIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: bat.charging
                text: "bolt"
                size: Tk.iconSize.small
                color: bc.accentColour
                fill: 1
              }
              MText {
                anchors.verticalCenter: parent.verticalCenter
                visible: powerChip.hasWatts
                text: powerChip.watts.toLocaleString(Qt.locale(), "f", 1) + " W"
                color: bc.accentColour
                font.pointSize: Tk.label.large
                weight: Font.Medium
              }
            }
            Behavior on scale { Anim { type: "fastSpatial" } }
            Behavior on opacity { Anim { type: "fastEffects" } }
          }
        }

        Item { Layout.fillHeight: true }

        MText {
          text: bat.dev ? Math.round(bat.dev.percentage * 100) + "%" : ""
          color: bc.accentColour
          font.pointSize: Tk.headline.medium
        }
        MText {
          Layout.fillWidth: true
          text: {
            const d = bat.dev
            if (!d) return ""
            if (d.state === UPowerDeviceState.FullyCharged || (bat.charging && Math.round(d.percentage * 100) === 100)) return "Fully charged!"
            if (bat.charging) {
              const t = bat.fmt(d.timeToFull)
              return t ? t + " until full" : "Calculating time until charged..."
            }
            const t = bat.fmt(d.timeToEmpty)
            return t ? t + " left" : "Calculating remaining battery life..."
          }
          color: bc.subTextColour
          font.pointSize: Tk.body.small
          elide: Text.ElideRight
          animate: true
        }
      }

      component Profile: Rectangle {
        id: segment
        required property int profile
        required property string icon
        property bool first
        property bool last
        readonly property bool active: PowerProfiles.profile === segment.profile
        readonly property real outerRadius: height / 2
        property real innerRadius: active ? height / 2 : Tk.rounding.small

        implicitWidth: active ? profiles.innerWidth - profiles.inactiveWidth * 2 - profileRow.spacing * 2 : profiles.inactiveWidth
        implicitHeight: profileIcon.implicitHeight + Tk.padding.small * 2
        color: active ? Colours.m3primary : Colours.m3surfaceContainerHighest
        topLeftRadius: first ? outerRadius : innerRadius
        bottomLeftRadius: first ? outerRadius : innerRadius
        topRightRadius: last ? outerRadius : innerRadius
        bottomRightRadius: last ? outerRadius : innerRadius
        clip: true

        StateLayer {
          color: segment.active ? Colours.m3onPrimary : Colours.m3onSurface
          onClicked: PowerProfiles.profile = segment.profile
        }
        // Measures the profile's name (Caelestia's TextMetrics), never shown.
        MText {
          id: labelSize
          visible: false
          text: bat.profileName(segment.profile)
          font.pointSize: Tk.label.large
          weight: Font.Medium
        }
        Row {
          anchors.centerIn: parent
          spacing: segment.active ? Tk.spacing.extraSmall : 0
          MIcon {
            id: profileIcon
            anchors.verticalCenter: parent.verticalCenter
            text: segment.icon
            size: Tk.iconSize.medium
            color: segment.active ? Colours.m3onPrimary : Colours.m3onSurfaceVariant
            fill: segment.active ? 1 : 0
            Behavior on fill { Anim { type: "effects" } }
          }
          MText {
            anchors.verticalCenter: parent.verticalCenter
            // Sized from labelSize, not its own implicitWidth: an elided
            // Text bound to its own implicit width loops and can stick at 0,
            // leaving the selected profile with no name.
            width: segment.active ? Math.max(0, Math.min(Math.ceil(labelSize.implicitWidth) + 1, segment.width - profileIcon.implicitWidth - Tk.spacing.extraSmall - Tk.padding.small * 2)) : 0
            text: labelSize.text
            color: Colours.m3onPrimary
            font.pointSize: labelSize.font.pointSize
            weight: labelSize.weight
            elide: Text.ElideRight
            opacity: segment.active ? 1 : 0
            Behavior on opacity { Anim { type: "effects" } }
          }
          Behavior on spacing { Anim { type: "fastSpatial" } }
        }
        Behavior on implicitWidth { Anim { type: "fastSpatial" } }
        Behavior on innerRadius { Anim { type: "effects" } }
        Behavior on color { CAnim {} }
      }
    }
  }

  // ---------------------------------------------------- keyboard layout
  // Caelestia bar/popouts/kblayout/KbLayout.qml: the other configured
  // layouts (click to switch; XKB only takes the first 4), a divider, then
  // the active one, which pops in again on every change. The list and row
  // animations are Caelestia's own NumberAnimations, ported as written.
  Component {
    id: kblayout
    ColumnLayout {
      id: kb
      width: Tk.sizes.kbLayoutWidth
      spacing: Tk.spacing.small
      Component.onCompleted: KbService.refresh()

      Heading { Layout.rightMargin: Tk.padding.extraSmall; text: "Keyboard layouts" }

      ListView {
        id: kbList
        Layout.fillWidth: true
        Layout.rightMargin: Tk.padding.extraSmall
        Layout.topMargin: Tk.spacing.small
        clip: true
        interactive: true
        implicitHeight: Math.min(contentHeight, Tk.px(320))
        visible: count > 0
        spacing: Tk.spacing.small
        // Keyed by token, so a re-read of the same layouts keeps the rows.
        model: ScriptModel {
          objectProp: "token"
          values: KbService.layouts.filter(l => l.index !== KbService.activeIndex)
        }

        add: Transition {
          NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 140 }
          NumberAnimation { properties: "y"; duration: 180; easing.type: Easing.OutCubic }
        }
        remove: Transition { NumberAnimation { properties: "opacity"; to: 0; duration: 100 } }
        move: Transition { NumberAnimation { properties: "y"; duration: 180; easing.type: Easing.OutCubic } }
        displaced: Transition { NumberAnimation { properties: "y"; duration: 180; easing.type: Easing.OutCubic } }

        delegate: Item {
          id: kbRow
          required property var modelData
          readonly property bool isDisabled: modelData.index > 3
          width: kbList.width
          height: Math.max(Tk.px(36), kbRowText.implicitHeight + Tk.padding.small)
          ToolTip.visible: isDisabled && kbHover.hovered
          ToolTip.text: "XKB limitation: maximum 4 layouts allowed"
          HoverHandler { id: kbHover }

          Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - Tk.px(4)
            property real radius: Tk.rounding.full
            StateLayer {
              disabled: kbRow.isDisabled
              onClicked: if (!kbRow.isDisabled) KbService.switchTo(kbRow.modelData.index)
            }
          }
          MText {
            id: kbRowText
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Tk.padding.extraSmall
            anchors.rightMargin: Tk.padding.extraSmall
            text: kbRow.modelData.label
            elide: Text.ElideRight
            opacity: kbRow.isDisabled ? 0.4 : 1
          }
        }
      }

      Rectangle {
        visible: KbService.activeLabel.length > 0
        Layout.fillWidth: true
        Layout.rightMargin: Tk.padding.extraSmall
        Layout.topMargin: Tk.spacing.small
        implicitHeight: 1
        color: Colours.m3onSurfaceVariant
        opacity: 0.35
      }

      RowLayout {
        id: activeRow
        visible: KbService.activeLabel.length > 0
        Layout.fillWidth: true
        Layout.rightMargin: Tk.padding.extraSmall
        Layout.topMargin: Tk.spacing.small
        spacing: Tk.spacing.small

        MIcon { text: "keyboard"; color: Colours.m3primary }
        MText {
          Layout.fillWidth: true
          text: KbService.activeLabel
          elide: Text.ElideRight
          font.pointSize: Tk.body.medium
          weight: Font.Medium
          color: Colours.m3primary
        }

        Connections {
          target: KbService
          function onActiveLabelChanged() { if (activeRow.visible) popIn.restart() }
        }
        SequentialAnimation {
          id: popIn
          ParallelAnimation {
            NumberAnimation { target: activeRow; property: "opacity"; to: 0; duration: 70 }
            NumberAnimation { target: activeRow; property: "scale"; to: 0.92; duration: 70 }
          }
          ParallelAnimation {
            NumberAnimation { target: activeRow; property: "opacity"; to: 1; duration: 160; easing.type: Easing.OutCubic }
            NumberAnimation { target: activeRow; property: "scale"; to: 1; duration: 220; easing.type: Easing.OutBack }
          }
        }
      }
    }
  }

  // -------------------------------------------------------- lock status
  Component {
    id: lockstatus
    ColumnLayout {
      spacing: Tk.spacing.small
      MText { text: root.host.capsLock ? "Caps lock enabled" : "Caps lock disabled" }
      MText { text: root.host.numLock ? "Num lock enabled" : "Num lock disabled" }
    }
  }

  // ------------------------------------------------------ system update
  // No Caelestia original: the stock bar's "Pending Omarchy Updates" tooltip,
  // with the lines omarchy-update-available printed and a button to run it.
  Component {
    id: update
    ColumnLayout {
      spacing: Tk.spacing.small
      MText { text: "Pending Omarchy updates"; weight: Font.Medium }
      Repeater {
        model: UpdateService.lines
        Sub { required property string modelData; text: modelData }
      }
      WideButton {
        icon: UpdateService.running ? "downloading" : "system_update_alt"
        label: UpdateService.running ? "Updating..." : "Update"
        onClicked: if (!UpdateService.running) UpdateService.update()
      }
    }
  }

  // ---------------------------------------------------------- tray menu
  Component {
    id: traymenu
    Item {
     implicitWidth: stack.currentItem ? stack.currentItem.implicitWidth : 0
     implicitHeight: stack.currentItem ? stack.currentItem.implicitHeight : 0
     // Keys (from the bar focus mode, Menu / Shift+F10 on a tray item):
     // Right opens a submenu, Left goes back, a letter jumps to the next
     // entry starting with it.
     function navHorizontal(dx) {
       const entry = root.nearest(root.cursor, "navLabelText")
       if (dx > 0 && entry && entry.modelData.hasChildren) { root.cursor.navActivate(); return true }
       if (dx < 0 && stack.depth > 1) { stack.pop(); return true }
       return false
     }
     function navText(t) {
       const ts = root.navTargets()
       const from = Math.max(0, ts.indexOf(root.cursor))
       const want = t.toLowerCase()
       for (let k = 1; k <= ts.length; k++) {
         const i = (from + k) % ts.length
         const entry = root.nearest(ts[i], "navLabelText")
         if (entry && entry.navLabelText().toLowerCase().startsWith(want)) { root.cursorIndex = i; root.setCursor(ts[i]); return }
       }
     }
     StackView {
      id: stack
      anchors.fill: parent
      // A new page: the cursor starts again on its first entry.
      onDepthChanged: root.resetCursor()
      initialItem: menuPage.createObject(null, { handle: root.trayItem ? root.trayItem.menu : null })
      pushEnter: null; pushExit: null; popEnter: null; popExit: null
      replaceEnter: null; replaceExit: null

      // Hovering another tray icon keeps the page loaded (the name stays
      // "traymenu"), and initialItem is read only once: start over on the
      // new item's menu.
      Connections {
        target: root
        function onTrayItemChanged() {
          stack.replace(null, menuPage.createObject(null, { handle: root.trayItem ? root.trayItem.menu : null }))
        }
      }

      Component {
        id: menuPage
        // Caelestia TrayMenu.qml SubMenu.
        Item {
          id: page
          property var handle
          property bool isSub: false
          readonly property bool hasChildren: opener.children.values.some(e => !e.isSeparator)
          property bool shown: false
          readonly property real padding: Tk.padding.small
          readonly property real spacing: Tk.spacing.small
          // A menu with nothing in it collapses the popout, as Caelestia's
          // (its size cancels the popout's padding).
          implicitWidth: hasChildren ? Tk.sizes.trayMenuWidth + padding * 2 : -Tk.padding.large * 2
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
              model: opener.children
              Item {
                id: entry
                required property var modelData
                // Menu text without its mnemonic markers (_File, &File).
                function navLabelText() { return String(modelData.text || "").replace(/[_&]/g, "") }
                width: Tk.sizes.trayMenuWidth
                height: modelData.isSeparator ? 1 : label.implicitHeight
                Rectangle {
                  visible: entry.modelData.isSeparator
                  anchors.fill: parent
                  color: Colours.m3outlineVariant
                }
                Item {
                  visible: !entry.modelData.isSeparator
                  anchors.fill: parent
                  StateLayer {
                    // The veil overhangs the row (Caelestia's negative margins).
                    anchors.margins: -Tk.padding.extraSmall / 2
                    anchors.leftMargin: -Tk.padding.small
                    anchors.rightMargin: -Tk.padding.small
                    radius: Tk.rounding.full
                    disabled: !entry.modelData.enabled
                    onClicked: {
                      if (entry.modelData.hasChildren) stack.push(menuPage.createObject(null, { handle: entry.modelData, isSub: true }))
                      else { entry.modelData.triggered(); root.closeRequested() }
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
  }

  // ------------------------------------------------------ active window
  // Caelestia bar/popouts/ActiveWindow.qml: the app icon, title and class
  // over a live preview. The chevron detaches the popout into the window
  // info panel (Wrapper.qml detach("winfo")).
  Component {
    id: activewindow
    Item {
      id: aw
      readonly property var tl: Sys.activeToplevel
      readonly property var ipc: tl ? tl.lastIpcObject : null
      implicitWidth: tl ? awCol.implicitWidth : -Tk.padding.extraLargeIncreased
      implicitHeight: awCol.implicitHeight

      Column {
        id: awCol
        anchors.centerIn: parent
        spacing: Tk.spacing.medium

        RowLayout {
          anchors.left: parent.left
          anchors.right: parent.right
          spacing: Tk.spacing.medium

          IconImage {
            asynchronous: true
            Layout.alignment: Qt.AlignVCenter
            implicitSize: awDetails.implicitHeight
            source: WindowIcons.source({
              class: aw.ipc ? aw.ipc.class : "",
              initialClass: aw.ipc ? aw.ipc.initialClass : "",
              title: aw.tl ? aw.tl.title : "",
              initialTitle: aw.ipc ? aw.ipc.initialTitle : ""
            })
          }
          ColumnLayout {
            id: awDetails
            Layout.fillWidth: true
            spacing: 0
            MText {
              Layout.fillWidth: true
              text: aw.tl ? aw.tl.title : ""
              font.pointSize: Tk.body.medium
              elide: Text.ElideRight
            }
            MText {
              Layout.fillWidth: true
              text: aw.ipc ? (aw.ipc.class || "") : ""
              color: Colours.m3onSurfaceVariant
              elide: Text.ElideRight
            }
          }
          Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: expandIcon.implicitHeight + Tk.padding.small
            implicitHeight: expandIcon.implicitHeight + Tk.padding.small
            StateLayer {
              radius: Tk.rounding.large
              onClicked: root.switchRequested("winfo", "")
            }
            MIcon {
              id: expandIcon
              anchors.centerIn: parent
              anchors.horizontalCenterOffset: size * 0.05
              text: "chevron_right"
              size: Tk.iconSize.large
            }
          }
        }

        ClippingWrapperRectangle {
          color: "transparent"
          radius: Tk.rounding.medium
          ScreencopyView {
            captureSource: aw.tl ? aw.tl.wayland : null
            live: visible
            constraintSize.width: Tk.sizes.windowPreviewSize
            constraintSize.height: Tk.sizes.windowPreviewSize
          }
        }
      }
    }
  }

  // --------------------------------------------------------- window info
  // The detached window info panel (Caelestia modules/windowinfo), shown as
  // a held popout: it has the keyboard, and Escape or a click outside closes it.
  Component {
    id: winfo
    WindowInfo {
      open: root.open && root.name === "winfo"
      screen: root.screen
      client: Sys.activeToplevel
      onCloseRequested: root.closeRequested()
    }
  }
}
