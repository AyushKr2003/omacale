import QtQuick
import QtQuick.Layouts
import "../../.."

// Profile picture shape picker styled like LogoPicker, drawing every MShape
// defined in components/shapes/ShapeGeom.js.
ConnectedRect {
  id: root
  property var settings
  property var row
  readonly property string key: row && row.key ? row.key : "dashboard.profileShape"
  readonly property string current: Config.get(key) || "pill"
  readonly property var shapes: [
    { id: "pill", label: "Pill" },
    { id: "circle", label: "Circle" },
    { id: "square", label: "Square" },
    { id: "slanted", label: "Slanted" },
    { id: "oval", label: "Oval" },
    { id: "triangle", label: "Triangle" },
    { id: "arrow", label: "Arrow" },
    { id: "diamond", label: "Diamond" },
    { id: "pentagon", label: "Pentagon" },
    { id: "gem", label: "Gem" },
    { id: "sunny", label: "Sunny" },
    { id: "verySunny", label: "Very sunny" },
    { id: "cookie4", label: "Cookie 4" },
    { id: "cookie6", label: "Cookie 6" },
    { id: "cookie7", label: "Cookie 7" },
    { id: "cookie9", label: "Cookie 9" },
    { id: "cookie12", label: "Cookie 12" },
    { id: "clover4", label: "Clover 4" },
    { id: "clover8", label: "Clover 8" },
    { id: "softBurst", label: "Soft burst" },
    { id: "flower", label: "Flower" },
    { id: "puffy", label: "Puffy" },
    { id: "puffyDiamond", label: "Puffy diamond" },
    { id: "bun", label: "Bun" },
    { id: "heart", label: "Heart" },
    { id: "ghostish", label: "Ghostish" },
    { id: "arch", label: "Arch" },
    { id: "fan", label: "Fan" },
    { id: "clamShell", label: "Clam shell" }
  ]
  function labelFor(id) {
    const s = shapes.find(x => x.id === id)
    return s ? s.label : id
  }

  implicitHeight: col.implicitHeight + Tk.padding.largeIncreased * 2

  ColumnLayout {
    id: col
    anchors.fill: parent
    anchors.margins: Tk.padding.largeIncreased
    spacing: Tk.spacing.large

    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.medium
      RowLabel {
        Layout.fillWidth: true
        text: root.row && root.row.label ? root.row.label : "Profile picture shape"
        subtext: root.labelFor(root.current)
      }
      MShape {
        shape: root.current
        implicitSize: Tk.iconSize.large
        color: Colours.m3tertiary
      }
    }

    Flow {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      Repeater {
        model: root.shapes
        Item {
          id: tile
          required property var modelData
          readonly property bool selected: root.current === modelData.id
          width: ring.width; height: ring.height
          Rectangle {
            id: ring
            width: Tk.px(48); height: Tk.px(48)
            radius: tile.selected ? Tk.rounding.medium : width / 2
            color: tile.selected ? Colours.m3primaryContainer : Colours.m3surfaceContainerHighest
            border.width: tile.selected ? 2 : 0
            border.color: Colours.m3primary
            Behavior on radius { Anim {} }
            Behavior on color { CAnim {} }
            StateLayer {
              color: tile.selected ? Colours.m3onPrimaryContainer : Colours.m3onSurface
              onClicked: Config.set(root.key, tile.modelData.id)
            }
            MShape {
              anchors.centerIn: parent
              implicitSize: Tk.px(26)
              shape: tile.modelData.id
              color: tile.selected ? Colours.m3onPrimaryContainer : Colours.m3onSurfaceVariant
            }
          }
        }
      }
    }
  }
}
