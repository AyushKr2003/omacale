import QtQuick
import "../.."

// Draws the bar's island shapes inside glassBody so they share the drawers'
// shadow, opacity and surface colour. Rects arrive in window coordinates (already
// slid with the bar). Nothing is instantiated while islands are off.
Item {
  id: root

  property var rects: []
  property color color: Qt.alpha(Colours.m3surface, 1)
  property real radius: Math.min(Tk.rounding.extraLarge, Tk.barWidth / 2)
  property vector4d glassA: Glass.a
  property vector4d glassB: Glass.b
  property vector4d glassC: Qt.vector4d(0, Glass.c.y, Glass.c.z, Glass.c.w)
  property vector4d glassD: Glass.d
  property vector2d pointer: Qt.vector2d(0, 0)
  property var backdrop: null
  property var frosted: null

  readonly property int count: Tk.islands && rects ? rects.length : 0

  Loader {
    anchors.fill: parent
    active: Tk.islands && !Glass.enabled
    sourceComponent: Item {
      Repeater {
        model: root.count
        Rectangle {
          required property int index
          readonly property var r: root.rects[index]
          visible: !!r && r[2] > 0.5 && r[3] > 0.5
          x: r ? r[0] : 0
          y: r ? r[1] : 0
          width: r ? r[2] : 0
          height: r ? r[3] : 0
          radius: root.radius
          color: root.color
        }
      }
    }
  }

  Loader {
    anchors.fill: parent
    active: Tk.islands && Glass.enabled
    sourceComponent: Item {
      Image { id: noBg; visible: false }
      Repeater {
        model: Math.ceil(root.count / 11)
        BlobSurface {
          required property int index
          width: root.width
          height: root.height
          framed: false
          smoothing: 1.5
          cornerFill: false
          radius: root.radius
          color: root.color
          rects: root.rects.slice(index * 11, index * 11 + 11)
          glassA: root.glassA
          glassB: root.glassB
          glassC: root.glassC
          glassD: root.glassD
          pointer: root.pointer
          backdrop: root.backdrop || noBg
          frosted: root.frosted || noBg
        }
      }
    }
  }
}
