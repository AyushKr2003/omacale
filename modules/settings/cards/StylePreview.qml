import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../.."

// The top of the fork's nexus/pages/WallpaperAndStyle.qml: the wallpaper, and
// the ways to its two pages. On Colours (`row.shell`) a live miniature of
// Omacale is on top of it, drawn by the same blob shader as the real frame, so
// every colour change is previewed instantly.
ColumnLayout {
  id: root
  property var settings
  property var row
  // aether (an optional theme generator) is offered only when installed.
  property bool hasAether: false
  // holdCurrent already reads the image path. Only videos need the picker
  // thumbnail cache, and only the Colours page offers "From wallpaper".
  readonly property string videoPath: Wallpapers.isVideo(Wallpapers.currentWall) ? Wallpapers.currentWall : ""
  onVideoPathChanged: if (videoPath && !Wallpapers.currentThumb) Wallpapers.reload("wallpapers")
  Process {
    running: root.mini
    command: ["sh", "-c", "command -v aether"]
    onExited: code => root.hasAether = code === 0
  }
  property bool first
  property bool last
  readonly property bool mini: !!row && !!row.shell
  spacing: Tk.spacing.large

  // The card shows the current background, so it keeps it live while open.
  QtObject {
    Component.onCompleted: Wallpapers.holdCurrent()
    Component.onDestruction: Wallpapers.releaseCurrent()
  }

  readonly property real sw: settings ? settings.screenWidth : 1920
  readonly property real sh: settings ? settings.screenHeight : 1080

  Item {
    id: card
    Layout.alignment: Qt.AlignHCenter
    // WallpaperAndStyle.qml: at most two fifths of the page's width high.
    readonly property real tall: Math.min(Math.round(root.width * 0.4), root.width / root.sw * root.sh)
    implicitWidth: root.mini ? root.width : Math.round(tall / root.sh * root.sw)
    implicitHeight: Math.round(implicitWidth / root.sw * root.sh)
    readonly property real s: width / root.sw
    // The miniature UI at Omacale's scale; the frame (border, rounding) is px, so `s`.
    readonly property real u: s * Tk.uiScale

    Rectangle { id: mask; anchors.fill: parent; radius: Tk.rounding.large; visible: false; layer.enabled: true }

    Item {
      anchors.fill: parent
      layer.enabled: true
      layer.effect: ShaderMaskEffect { maskItem: mask }

      Rectangle { anchors.fill: parent; color: Colours.m3surfaceContainer }
      // The background itself, not the current/background symlink: Omarchy
      // switches wallpapers by retargeting the link, so its URL never
      // changed and the card kept the old picture until Settings reopened.
      // A video has no image of its own: its thumbnail, else the link.
      Image {
        anchors.fill: parent
        source: Wallpapers.currentWall && !root.videoPath ? Wallpapers.url(Wallpapers.currentWall)
          : Wallpapers.currentThumb ? Wallpapers.url(Wallpapers.currentThumb)
          : "file://" + Quickshell.env("HOME") + "/.local/state/omarchy/current/background"
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1024
        asynchronous: true
        cache: false
      }

      // Miniature shell
      Item {
        visible: root.mini
        anchors.fill: parent
        readonly property real s: card.s
        readonly property real u: card.u
        readonly property real bw: Tk.barWidth * s
        // What an edge without the bar takes: the border's, or the gap a floating drawer keeps.
        readonly property real bt: Tk.edgeGap * s
        // The bar's edge: its breadth, and the gap off the screen and to the drawers when it floats.
        readonly property real gap: Tk.islandGap * s
        readonly property real bz: bw + 2 * gap
        // The frame's breadth on each edge: the bar's on its own, the border's elsewhere.
        readonly property real il: Tk.barEdge === "left" ? bz : bt
        readonly property real ir: Tk.barEdge === "right" ? bz : bt
        readonly property real it: Tk.barEdge === "top" ? bz : bt
        readonly property real ib: Tk.barEdge === "bottom" ? bz : bt
        readonly property real dw: 860 * u
        readonly property real dh: 360 * u
        layer.enabled: Config.o.appearance.shadow
        layer.effect: MultiEffect { shadowEnabled: true; blurMax: 12; shadowColor: Qt.alpha("black", 0.6) }

        // Floating bar pills in screen coordinates: one, or (sections, widgets)
        // one behind each end group of the mini bar.
        readonly property bool vert: Tk.barVertical
        readonly property real barLen: vert ? height : width
        readonly property real barX: !vert ? gap : Tk.barEdge === "left" ? gap : width - gap - bw
        readonly property real barY: vert ? gap : Tk.barEdge === "top" ? gap : height - gap - bw
        readonly property real startLen: 251 * card.u
        readonly property real endLen: 224 * card.u
        function pill(a, l) { return vert ? [barX, a, bw, l] : [a, barY, l, bw] }
        readonly property var pills: Tk.islandMode === "unified" ? [pill(gap, barLen - 2 * gap)]
          : [pill(gap, startLen), pill(barLen - gap - endLen, endLen)]

        BlobSurface {
          anchors.fill: parent
          framed: !Tk.islands
          // The islands are apart; the arc where a drawer meets the frame has no frame to meet.
          cornerFill: !Tk.islands
          smoothing: Tk.islands ? 1.5 : Tk.smoothing * parent.s
          frameRadius: Tk.borderRounding * parent.s
          radius: Tk.rounding.extraLarge * parent.s
          hole: Qt.rect(parent.il, parent.it, width - parent.il - parent.ir, height - parent.it - parent.ib)
          rects: [[parent.il + (width - parent.il - parent.ir - parent.dw) / 2, parent.it, parent.dw, parent.dh]]
            .concat(Tk.islands ? parent.pills : [])
        }

        // mini bar: a strip along the left edge, turned a quarter for the top and
        // bottom ones (its start stays at the left) and moved across for the
        // right and bottom.
        Item {
          id: miniBar
          readonly property bool vert: Tk.barVertical
          width: parent.bw
          height: vert ? parent.height : parent.width
          transformOrigin: Item.TopLeft
          rotation: vert ? 0 : -90
          // The group's gap along the bar, where the pill starts.
          readonly property real lead: parent.gap
          x: Tk.barEdge === "right" ? parent.width - parent.bw - parent.gap : Tk.barEdge === "left" ? parent.gap : 0
          y: Tk.barEdge === "top" ? parent.bw + parent.gap : Tk.barEdge === "bottom" ? parent.height - parent.gap : 0

          Column {
            x: (miniBar.width - width) / 2
            y: miniBar.lead + 16 * card.u
            spacing: 12 * card.u
            width: 40 * card.u
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 19 * card.u; height: width; radius: 4 * card.u; color: Colours.m3tertiary }
            Rectangle {
              width: parent.width; height: 5 * 36 * card.u + 8 * card.u
              radius: width / 2
              color: Colours.m3surfaceContainer
              Rectangle { x: 4 * card.u; y: 4 * card.u; width: parent.width - 8 * card.u; height: 32 * card.u; radius: width / 2; color: Colours.m3primary }
              Column {
                y: 4 * card.u + 32 * card.u + 4 * card.u
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4 * card.u
                Repeater { model: 4; Item { width: 32 * card.u; height: 32 * card.u
                  Rectangle { anchors.centerIn: parent; width: (index === 0 ? 11 : 8) * card.u; height: width; radius: index === 0 ? 2 * card.u : width / 2; color: index === 0 ? Colours.m3onSurface : Colours.m3outlineVariant } } }
              }
            }
          }
          Column {
            x: (miniBar.width - width) / 2
            anchors.bottom: parent.bottom
            anchors.bottomMargin: miniBar.lead + 16 * card.u
            spacing: 12 * card.u
            width: 40 * card.u
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 18 * card.u; height: 40 * card.u; radius: 4 * card.u; color: Qt.alpha(Colours.m3tertiary, 0.8) }
            Rectangle { width: parent.width; height: 110 * card.u; radius: width / 2; color: Colours.m3surfaceContainer
              Column { anchors.centerIn: parent; spacing: 10 * card.u
                Repeater { model: 3; Rectangle { width: 16 * card.u; height: width; radius: width / 2; color: Colours.m3secondary } } } }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 18 * card.u; height: width; radius: width / 2; color: Colours.m3error }
          }
        }

        // mini dashboard cards
        Grid {
          x: parent.il + (parent.width - parent.il - parent.ir - parent.dw) / 2 + 16 * card.u
          y: parent.it + 70 * card.u
          columns: 3
          spacing: 12 * card.u
          Rectangle { width: 275 * card.u; height: 120 * card.u; radius: 42 * card.u; color: Colours.m3surfaceContainer
            Rectangle { x: 30 * card.u; anchors.verticalCenter: parent.verticalCenter; width: 60 * card.u; height: width; radius: width / 2; color: Colours.m3secondary } }
          Rectangle { width: 340 * card.u; height: 120 * card.u; radius: 28 * card.u; color: Colours.m3surfaceContainer
            Rectangle { x: 20 * card.u; y: 16 * card.u; width: 46 * card.u; height: width; radius: 12 * card.u; color: Colours.m3primaryContainer }
            Rectangle { x: 90 * card.u; y: 20 * card.u; width: 120 * card.u; height: 32 * card.u; radius: height / 2; color: Colours.m3secondaryContainer } }
          Rectangle { width: 170 * card.u; height: 250 * card.u; radius: 56 * card.u; color: Colours.m3surfaceContainer
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 20 * card.u; width: 120 * card.u; height: width; radius: width / 2; color: Colours.m3surfaceContainerHigh; border.width: 5 * card.u; border.color: Colours.m3primary } }
        }
      }
    }
  }

  ButtonRow {
    visible: !root.mini
    Layout.alignment: Qt.AlignHCenter
    spacing: Tk.spacing.small
    component Way: IconTextButton {
      property string page
      type: "tonal"
      isRound: true
      shapeMorph: true
      fontSize: Tk.body.large
      horizontalPadding: Tk.padding.extraLarge
      verticalPadding: Tk.padding.medium
      onClicked: root.settings.push(page)
    }
    Way { icon: "wallpaper"; text: "Wallpapers"; page: "wallpapers" }
    Way { icon: "palette"; text: "Colours"; page: "colours" }
  }

  // Theme actions (Caelestia's "Wallpapers" / "Colours" buttons): a
  // ButtonRow of tonal pills that bulge when pressed. Sized as the other
  // Settings action buttons (body.medium, padding large/small): Caelestia's
  // body.large with extra-large padding came out bigger than anything else
  // on the page, with three buttons where Caelestia has two.
  ButtonRow {
    visible: root.mini
    Layout.alignment: Qt.AlignHCenter
    // As far from the rows under it as from the picture above it: the
    // Wallpapers / Themes rows follow straight on and the pills touched them.
    Layout.bottomMargin: root.spacing
    spacing: Tk.spacing.small
    component Action: IconTextButton {
      property string cmd
      property string picker: ""
      type: "tonal"
      isRound: true
      shapeMorph: true
      fontSize: Tk.body.medium
      horizontalPadding: Tk.padding.large
      verticalPadding: Tk.padding.small
      // The pickers follow Settings › Keybinds › Picker, as the binds do.
      onClicked: picker ? root.settings.pickerRequested(picker) : Sys.run(cmd)
    }
    Action { icon: "wallpaper"; text: "Wallpaper"; picker: "wallpaper" }
    Action { icon: "skip_next"; text: "Next wallpaper"; cmd: "omarchy-theme-bg-next" }
    Action { icon: "palette"; text: "Theme"; picker: "theme" }
    // A whole Omarchy theme from the wallpaper (aether, when installed), so
    // the apps, borders, GTK and the shell all change together. Light or dark
    // as the shell is now.
    Action {
      visible: root.hasAether && Wallpapers.currentWall !== "" && !root.videoPath
      icon: "auto_awesome"
      text: "From wallpaper"
      onClicked: Quickshell.execDetached(["aether", "--generate", Wallpapers.currentWall].concat(Colours.light ? ["--light-mode"] : []))
    }
  }
}
