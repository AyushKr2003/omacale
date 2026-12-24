import QtQuick
import Quickshell.Widgets
import "../../.."

// The top few of something as standing bars (the fork's subject and app
// charts, which are the same drawing twice).
Item {
  id: root
  property var items: []         // [{ name, secs, colour, icon, shape, source, clickable }]
  property int total: 0
  readonly property int most: items.length ? Math.max(1, items[0].secs) : 1
  readonly property real foot: Tk.px(60)
  readonly property real room: Math.max(Tk.px(72), height - foot - Tk.px(36))
  signal clicked(int index)

  // The bars rise again.
  property real grow: 1
  function rise() { rising.restart() }
  NumberAnimation { id: rising; target: root; property: "grow"; from: 0; to: 1; duration: 520 * Tk.animScale; easing.type: Easing.OutCubic }

  function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
  // Dark or light text, whichever shows on that colour.
  function over(c) {
    const lum = x => x.r * 0.299 + x.g * 0.587 + x.b * 0.114
    const a = Colours.palette.m3surface, b = Colours.m3onSurface
    return Math.abs(lum(a) - lum(c)) > Math.abs(lum(b) - lum(c)) ? a : b
  }

  Row {
    anchors.horizontalCenter: parent.horizontalCenter
    height: parent.height
    spacing: Tk.spacing.medium
    Repeater {
      model: root.items.length
      Item {
        id: col
        required property int index
        readonly property var d: root.items[index] || ({ name: "", secs: 0, colour: Colours.m3primary })
        readonly property bool first: index === 0
        readonly property real ratio: d.secs / root.most
        readonly property real strength: Math.max(0.2, 0.25 * ratio + 0.75 * (1 - index / Math.max(1, root.items.length - 1)))
        readonly property color low: first ? d.colour : root.mix(d.colour, Colours.m3primaryContainer, 0.55 - strength * 0.35)
        readonly property int hours: Math.floor(d.secs / 3600)
        width: Tk.px(first ? 88 : 68)
        height: parent.height
        opacity: Math.max(0, Math.min(1, root.grow * 2 - index * 0.2))

        Column {
          anchors.bottom: parent.bottom
          width: parent.width
          spacing: Tk.spacing.extraSmall
          MText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Math.round(col.d.secs / Math.max(1, root.total) * 100) + "%"
            font.pointSize: Tk.font(col.first ? 13 : 11)
            weight: Font.Bold
            color: col.first ? Colours.m3primary : Colours.m3secondary
          }
          Rectangle {
            width: parent.width
            height: Math.max(Tk.px(34), col.tall) * root.grow
            radius: Math.min(Tk.rounding.large, height / 2)
            gradient: Gradient {
              GradientStop { position: 0; color: col.first ? Qt.lighter(col.d.colour, 1.15) : root.mix(col.d.colour, Qt.rgba(1, 1, 1, 1), 0.35 - col.strength * 0.2) }
              GradientStop { position: 1; color: col.low }
            }
            Column {
              anchors.centerIn: parent
              MText { visible: col.hours > 0; anchors.horizontalCenter: parent.horizontalCenter; text: col.hours + "h"; font.pointSize: Tk.font(Math.round(8 + col.ratio * 8)); weight: Font.Bold; color: root.over(col.low) }
              MText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: col.d.secs < 60 ? col.d.secs + "s" : Math.floor(col.d.secs % 3600 / 60) + "m"
                font.pointSize: Tk.font(Math.round(8 + col.ratio * 6))
                weight: Font.DemiBold
                color: root.over(col.low)
              }
            }
            Loader {
              anchors.fill: parent
              active: !!col.d.clickable
              sourceComponent: StateLayer { radius: Tk.rounding.large; color: root.over(col.low); onClicked: root.clicked(col.index) }
            }
          }
          Item {
            width: parent.width
            height: root.foot
            Column {
              y: Tk.spacing.small
              width: parent.width
              spacing: Tk.spacing.extraSmall
              Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Tk.px(28)
                height: Tk.px(28)
                Loader {
                  anchors.fill: parent
                  active: !!col.d.source
                  sourceComponent: IconImage { asynchronous: true; source: col.d.source || "" }
                }
                MShape {
                  visible: !col.d.source
                  anchors.centerIn: parent
                  implicitSize: Tk.px(28)
                  shape: col.d.shape || "circle"
                  color: Colours.m3secondaryContainer
                  MIcon { anchors.centerIn: parent; text: col.d.icon || ""; color: Colours.m3onSecondaryContainer }
                }
              }
              MText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: col.d.name
                font.pointSize: Tk.label.small
                color: col.first ? Colours.m3primary : Colours.m3onSurfaceVariant
                elide: Text.ElideRight
                maximumLineCount: 1
              }
            }
          }
        }
        property real tall: ratio * root.room
        Behavior on tall { Anim {} }
      }
    }
  }
}
