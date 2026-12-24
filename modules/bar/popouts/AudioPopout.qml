import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "../../.."

// Caelestia bar/popouts/AudioPopout.qml: the output and input devices beside
// a tall volume slider, a card with a slider per app playing audio, and a
// button to the audio settings. Kept from before: `m` mutes, the wheel goes
// through omarchy-audio-output-volume, and the label selects a radio.
ColumnLayout {
  id: page
  property var popouts

  width: Tk.sizes.audioWidth
  spacing: Tk.spacing.medium
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
  readonly property real step: Config.o.services.volumeStep

  // The app list is a snapshot AudioService only keeps while someone uses it.
  Component.onCompleted: AudioService.users++
  Component.onDestruction: AudioService.users--
  PwObjectTracker { objects: [page.sink] }

  function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted }
  function stepVolume(d) { Quickshell.execDetached(["omarchy-audio-output-volume", (d > 0 ? "+" : "-") + step]) }
  // AudioService has no setter for it; the stream's own node takes the flag.
  function toggleStreamMute(n) { if (n && n.audio) n.audio.muted = !n.audio.muted }
  function navText(t) { if (t === "m") toggleMute() }

  // The icon of an app's stream: the one it names, its binary's or its name's
  // desktop entry, else a generic one.
  function streamIcon(n) {
    const p = AudioService.props(n)
    const app = p["application.name"] || (n ? n.description || n.name : "") || ""
    const names = [p["application.icon-name"]]
    const bin = p["application.process.binary"]
    const byBin = bin ? DesktopEntries.heuristicLookup(bin) : null
    if (byBin) names.push(byBin.icon)
    if (String(app).toLowerCase().includes("wallpaper")) names.push("preferences-desktop-wallpaper")
    const byName = app ? DesktopEntries.heuristicLookup(app) : null
    if (byName) names.push(byName.icon)
    for (const c of names) {
      const s = c ? IconFiles.source(c, "") : ""
      if (s !== "") return s
    }
    return IconFiles.source("audio-x-generic", "")
  }

  PopoutTitle { text: "Audio" }

  RowLayout {
    Layout.fillWidth: true
    spacing: Tk.spacing.medium

    ColumnLayout {
      Layout.fillWidth: true
      Layout.alignment: Qt.AlignTop
      spacing: Tk.spacing.medium

      PopoutCard {
        MText { text: "Output device"; font.pointSize: Tk.body.medium; weight: Font.Medium }
        Repeater {
          model: page.nodes.filter(n => n.isSink)
          Radio {
            required property var modelData
            label: AudioService.deviceName(modelData)
            checked: Pipewire.defaultAudioSink === modelData
            onClicked: Pipewire.preferredDefaultAudioSink = modelData
          }
        }
      }
      PopoutCard {
        MText { text: "Input device"; font.pointSize: Tk.body.medium; weight: Font.Medium }
        Repeater {
          model: page.nodes.filter(n => !n.isSink)
          Radio {
            required property var modelData
            label: AudioService.deviceName(modelData)
            checked: Pipewire.defaultAudioSource === modelData
            onClicked: Pipewire.preferredDefaultAudioSource = modelData
          }
        }
      }
    }

    // The OSD's vertical slider. Its handle carries the icon: a tap on it
    // mutes, a wheel step moves the volume, Left / Right with the key cursor.
    Item {
      id: vol
      Layout.fillHeight: true
      Layout.preferredWidth: Tk.sizes.osdSliderWidth
      Layout.minimumHeight: Tk.sizes.osdSliderHeight
      readonly property bool navTarget: true
      property bool focused: false
      function navActivate() { page.toggleMute() }
      function navAdjust(d) { page.stepVolume(d) }

      FilledSlider {
        id: slider
        anchors.fill: parent
        readonly property bool muted: !!(page.sink && page.sink.audio && page.sink.audio.muted)
        icon: AudioService.volumeIcon(value, muted)
        value: page.sink && page.sink.audio ? page.sink.audio.volume : 0
        onIconTapped: page.toggleMute()
        onMoved: { if (page.sink && page.sink.audio) { page.sink.audio.muted = false; page.sink.audio.volume = value } }
      }
      WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => page.stepVolume(e.angleDelta.y)
      }
      FocusRing { target: vol; innerRadius: width / 2; shown: vol.focused }
    }
  }

  // One row per app playing audio; none, no card.
  PopoutCard {
    visible: streamRep.count > 0
    Repeater {
      id: streamRep
      model: ScriptModel { values: AudioService.streams }
      RowLayout {
        id: stream
        required property var modelData
        readonly property bool muted: !!(modelData && modelData.audio && modelData.audio.muted)
        Layout.fillWidth: true
        spacing: Tk.spacing.medium

        // Tap: mute the app.
        Item {
          id: appIcon
          property real radius: width / 2
          Layout.preferredWidth: Tk.px(24)
          Layout.preferredHeight: Tk.px(24)
          readonly property string src: page.streamIcon(stream.modelData)
          ColouredIcon {
            anchors.fill: parent
            visible: Config.o.bar.tray.recolour
            colour: Colours.m3secondary
            source: appIcon.src
            opacity: stream.muted ? 0.38 : 1
          }
          IconImage {
            anchors.fill: parent
            visible: !Config.o.bar.tray.recolour
            source: appIcon.src
            opacity: stream.muted ? 0.38 : 1
          }
          StateLayer { onClicked: page.toggleStreamMute(stream.modelData) }
        }
        MSlider {
          Layout.fillWidth: true
          implicitHeight: Tk.padding.medium * 2
          radius: Tk.rounding.small
          value: stream.modelData && stream.modelData.audio ? stream.modelData.audio.volume : 0
          enabled: !stream.muted
          onMoved: v => AudioService.setStreamVolume(stream.modelData, v)
          WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => AudioService.setStreamVolume(stream.modelData,
              (stream.modelData && stream.modelData.audio ? stream.modelData.audio.volume : 0) + (e.angleDelta.y > 0 ? 1 : -1) * page.step / 100)
          }
        }
      }
    }
  }

  // Caelestia pads the audio popout by padding.medium below its layout.
  PopoutButton {
    Layout.bottomMargin: Tk.padding.medium
    icon: "settings"
    label: "Open settings"
    onClicked: { page.popouts.host.toggle("settings", "audio"); page.popouts.closeRequested() }
  }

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
}
