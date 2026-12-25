import QtQuick
import "../../.."
import "../../../core/LyricsModel.js" as LM

// Port of the fork's modules/background/lyrics/KaraokeWord.qml: per-word
// sweep shader and lift driven by LM.wordProgress. Game Mode turns both off.
Item {
  id: root

  property var groupData: ({})
  property real currentTime: 0
  property bool isLineActive: false
  property bool isLinePast: false
  property string fontFamily: Tk.sans
  property real fontPointSize: Tk.title.medium
  property int fontWeight: Font.Bold
  property color activeColor: Colours.m3primary
  property color unsungColor: Qt.alpha(Colours.m3onSurface, 0.45)
  property color glowColor: activeColor
  property real glowBoost: 0.4
  property bool wordLiftEnabled: true
  property real lyricsScale: 1.0
  property real trailingGapPx: 0
  property bool isBackground: false

  readonly property string wordStr: String((groupData && groupData.text) || "")
  readonly property bool trailingSpace: Boolean(groupData && groupData.trailingSpace)
  readonly property real progress: LM.wordProgress(groupData, currentTime, isLineActive, isLinePast)
  readonly property bool isSweeping: isLineActive && !GameMode.enabled && progress > 0.002 && progress < 0.998

  implicitWidth: wordText.implicitWidth + (trailingSpace ? Math.max(0, trailingGapPx - 1) : 0)
  implicitHeight: wordText.implicitHeight
  width: implicitWidth
  height: implicitHeight

  MText {
    id: wordText

    x: 0
    y: {
      if (!root.wordLiftEnabled || !root.isLineActive || GameMode.enabled) return 0
      if (root.progress <= 0.002) return 0
      if (root.progress < 0.998) return -2.8 * root.lyricsScale
      return -1.0 * root.lyricsScale
    }
    scale: (root.wordLiftEnabled && root.isSweeping && !GameMode.enabled) ? 1.032 : 1.0
    transformOrigin: Item.Center

    text: root.wordStr
    renderType: Text.QtRendering
    font.family: root.fontFamily
    font.pointSize: root.fontPointSize
    weight: root.fontWeight
    font.italic: root.isBackground
    leftPadding: 1
    rightPadding: root.isBackground ? 3 : 1
    topPadding: 1
    bottomPadding: 1
    // Shader samples white alpha and tints active/unsung itself; avoid a CAnim flash on exit.
    color: root.isSweeping ? "white" : (root.progress >= 0.998 ? root.activeColor : root.unsungColor)

    layer.enabled: root.isSweeping && wordText.implicitWidth > 0 && wordText.implicitHeight > 0
    layer.smooth: true
    layer.effect: ShaderEffect {
      property var source: null
      property real progress: root.progress
      property real feather: Math.max(0.06, Math.min(0.24, 14.0 / Math.max(24.0, wordText.implicitWidth)))
      property real glowBoost: root.isBackground ? root.glowBoost * 0.5 : root.glowBoost
      property color activeColor: root.activeColor
      property color unsungColor: root.unsungColor
      property color glowColor: root.glowColor

      blending: true
      fragmentShader: Qt.resolvedUrl("../../../shaders/karaokeword.frag.qsb")
    }

    Behavior on color { enabled: false }
    Behavior on y { enabled: !GameMode.enabled; Anim { type: "fastSpatial" } }
    Behavior on scale { enabled: !GameMode.enabled; Anim { type: "fastSpatial" } }
  }
}
