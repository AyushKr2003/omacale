import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../.."
import "../../core/DinoModel.js" as Dino

// The dinosaur game behind the empty sidebar's picture (the fork's
// components/DinoGame.qml). The rules are core/DinoModel.js.
//
// The fork gives the game the keyboard focus. In Omacale one item holds the
// drawers' keys (ScreenScope's drawerKeyItem), which passes them to key() and
// keyUp() while the game is up, so nothing has to hand the focus back.
Item {
  id: root

  property bool active: true
  signal exit()

  readonly property real unit: Tk.uiScale
  readonly property var game: Dino.create()
  // `game` is changed in place; what draws it reads this first.
  property int rev: 0
  readonly property string phase: { void(rev); return game.state }

  function jump() { Dino.jump(game); rev++ }
  function duck(on) { Dino.duck(game, on); rev++ }

  // Every key is the game's while it is up; Escape leaves it.
  function key(e) {
    e.accepted = true
    if (e.key === Qt.Key_Escape) { root.exit(); return }
    if (!e.isAutoRepeat) {
      const over = phase === "over"
      const name = e.key === Qt.Key_Up ? "up" : e.key === Qt.Key_Down ? "down"
        : e.key === Qt.Key_Left ? "left" : e.key === Qt.Key_Right ? "right" : ""
      if (Dino.codeKey(game, name) && over) return
    }
    if (e.key === Qt.Key_Space || e.key === Qt.Key_Up) {
      // A key still held from the last jump doesn't start the next game.
      if (phase === "playing" || !e.isAutoRepeat) jump()
    } else if (e.key === Qt.Key_Down || e.key === Qt.Key_S) duck(true)
  }
  function keyUp(e) {
    e.accepted = true
    if (!e.isAutoRepeat && (e.key === Qt.Key_Down || e.key === Qt.Key_S)) duck(false)
  }

  FrameAnimation {
    running: root.active && root.phase === "playing"
    onTriggered: {
      Dino.step(root.game, frameTime, root.width / root.unit, Math.random)
      root.rev++
    }
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    preventStealing: true
    onPressed: e => { if (e.button === Qt.RightButton) root.duck(true); else root.jump() }
    onReleased: e => { if (e.button === Qt.RightButton) root.duck(false) }
    onCanceled: root.duck(false)
  }

  Rectangle {
    id: ground
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Tk.px(40)
    height: 2
    color: Colours.m3outlineVariant
  }

  // The static list keeps the four pictures; each looks its obstacle up.
  Repeater {
    model: 4
    Sprite {
      required property int index
      readonly property var obstacle: { void(root.rev); return root.game.obstacles[index] || null }
      visible: obstacle !== null
      x: { void(root.rev); return obstacle ? obstacle.x * root.unit : 0 }
      y: obstacle ? ground.y - (obstacle.lift + obstacle.h) * root.unit : 0
      width: obstacle ? obstacle.w * root.unit : 0
      height: obstacle ? obstacle.h * root.unit : 0
      picture: !obstacle ? "" : obstacle.type === "cactus" ? "1_Cactus_Chrome_Dino"
        : obstacle.type === "cacti" ? "3_Cactus_Chrome_Dino" : "Chrome_Pterodactyl"
      colour: Colours.m3primaryContainer
    }
  }

  Sprite {
    readonly property bool ducking: { void(root.rev); return root.game.ducking }
    readonly property real alt: { void(root.rev); return root.game.alt }
    readonly property string leg: { void(root.rev); return root.game.frame ? "Right" : "Left" }
    x: Dino.DINO_X * root.unit
    y: ground.y - height - alt * root.unit
    width: (ducking ? Dino.DUCK : Dino.STAND).w * root.unit
    height: (ducking ? Dino.DUCK : Dino.STAND).h * root.unit
    picture: root.phase === "over" ? "Dead_Chrome_T-Rex"
      : alt > 1 ? "Chrome_T-Rex_Left_Run"
      : "Chrome_T-Rex_" + leg + (ducking ? "_Duck" : "_Run")
    colour: Colours.m3primary
  }

  IconButton {
    anchors.top: parent.top
    anchors.left: parent.left
    icon: "close"
    onClicked: root.exit()
  }

  Row {
    anchors.top: parent.top
    anchors.right: parent.right
    spacing: Tk.spacing.medium

    Score {
      readonly property int high: { void(root.rev); return root.game.high }
      text: "HI " + String(high).padStart(5, "0")
      weight: Font.Medium
      opacity: high > 0 ? 0.7 : 0
      Behavior on opacity { Anim { type: "effects" } }
    }
    Score {
      text: { void(root.rev); return String(root.game.score).padStart(5, "0") }
      weight: Font.Bold
    }
  }

  ColumnLayout {
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -Tk.px(20)
    spacing: Tk.spacing.medium
    visible: root.phase === "ready"

    MText {
      Layout.alignment: Qt.AlignHCenter
      text: "PLAY DINO RUNNER"
      color: Colours.m3primary
      font.pointSize: Tk.title.small
      weight: Font.Bold
    }
    MText {
      Layout.alignment: Qt.AlignHCenter
      text: "Press Space to Start, Down to Duck"
      color: Colours.m3outline
    }
  }

  ColumnLayout {
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -Tk.px(20)
    spacing: Tk.spacing.medium
    visible: root.phase === "over"

    MText {
      Layout.alignment: Qt.AlignHCenter
      text: "G A M E   O V E R"
      color: Colours.m3error
      font.pointSize: Tk.title.medium
      weight: Font.Bold
    }
    MText {
      Layout.alignment: Qt.AlignHCenter
      text: { void(root.rev); return "Score: " + root.game.score }
      color: Colours.m3outline
      font.pointSize: Tk.body.medium
    }
    IconButton {
      Layout.alignment: Qt.AlignHCenter
      icon: "refresh"
      onClicked: root.jump()
    }
  }

  component Score: MText {
    color: Colours.m3outline
    font.family: Tk.mono
    font.pointSize: Tk.body.small
  }

  component Sprite: Image {
    property string picture
    property color colour
    source: picture ? Qt.resolvedUrl("../../assets/dino/" + picture + ".png") : ""
    fillMode: Image.PreserveAspectFit
    layer.enabled: visible
    layer.effect: MultiEffect {
      colorization: 1
      brightness: 1
      colorizationColor: colour
    }
  }
}
