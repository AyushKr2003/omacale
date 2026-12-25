import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../.."
import "../../core/DinoModel.js" as Dino

// The dinosaur game behind the lock screen's empty notification state
// (the fork's components/DinoGame.qml, rules in core/DinoModel.js).
//
// Unlike the sidebar version, this view never takes keyboard focus and runs no
// animation of its own: LockUi owns both the single DinoModel state and the
// FrameAnimation so LockUi's key grab stays intact and the LockUnlockFx
// overlay mirror stays in step with it.
Item {
  id: root

  property var lock: null
  signal exit()

  readonly property real unit: Tk.uiScale
  readonly property var game: root.lock ? root.lock.dinoModel : null
  // `game` is mutated in place; reading `rev` keeps bindings reactive.
  readonly property int rev: root.lock ? root.lock.dinoRev : 0
  readonly property string phase: { void(rev); return game ? game.state : "ready" }

  function reportWidth() {
    if (visible && root.lock && width > 0 && unit > 0)
      root.lock.setDinoWidth(width / unit)
  }
  onWidthChanged: reportWidth()
  onVisibleChanged: reportWidth()
  Component.onCompleted: reportWidth()

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    preventStealing: true
    onPressed: e => {
      if (!root.lock)
        return
      if (e.button === Qt.RightButton)
        root.lock.dinoDuck(true)
      else
        root.lock.dinoJump()
    }
    onReleased: e => {
      if (root.lock && e.button === Qt.RightButton)
        root.lock.dinoDuck(false)
    }
    onCanceled: if (root.lock) root.lock.dinoDuck(false)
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

  // Static pool of four sprites, each looking up its current obstacle.
  Repeater {
    model: 4
    Sprite {
      required property int index
      readonly property var obstacle: { void(root.rev); return root.game ? (root.game.obstacles[index] || null) : null }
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
    readonly property bool ducking: { void(root.rev); return root.game ? root.game.ducking : false }
    readonly property real alt: { void(root.rev); return root.game ? root.game.alt : 0 }
    readonly property string leg: { void(root.rev); return root.game && root.game.frame ? "Right" : "Left" }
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
      readonly property int high: { void(root.rev); return root.game ? root.game.high : 0 }
      text: "HI " + String(high).padStart(5, "0")
      weight: Font.Medium
      opacity: high > 0 ? 0.7 : 0
      Behavior on opacity { Anim { type: "effects" } }
    }
    Score {
      text: { void(root.rev); return String(root.game ? root.game.score : 0).padStart(5, "0") }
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
      text: { void(root.rev); return "Score: " + (root.game ? root.game.score : 0) }
      color: Colours.m3outline
      font.pointSize: Tk.body.medium
    }
    IconButton {
      Layout.alignment: Qt.AlignHCenter
      icon: "refresh"
      onClicked: if (root.lock) root.lock.dinoJump()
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
