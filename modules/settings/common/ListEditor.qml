import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."

// The fork's nexus/common/ListEditor.qml: a connected list whose rows are
// dragged into order, switched on and off, and taken off with their bin. The
// rows are ids; the owner says what each is called and whether it is on, so
// flipping a switch never rebuilds the list.
ListView {
  id: root

  // Set together with `itemMoved`: the list keeps the dropped order itself
  // until the new one comes back.
  property alias ids: values.values
  property bool first: true
  property var labelFor: id => id
  property var isOn: id => true
  property var canRemove: id => true
  signal itemMoved(int from, int to)
  signal itemRemoved(string id)
  signal itemToggled(string id, bool on)

  // Past an end the row follows the pointer less and less.
  function damp(over, max) { return over / (1 + over / max) }

  Layout.fillWidth: true
  implicitHeight: contentHeight
  spacing: Tk.spacing.extraSmall / 2
  interactive: false

  model: DelegateModel {
    id: visual
    model: ScriptModel { id: values }
    delegate: Item {
      id: item

      required property string modelData
      readonly property int place: DelegateModel.itemsIndex
      readonly property bool on: root.isOn(modelData)
      property bool held: false
      property point pressPos
      property int pressIndex: 0
      property real lastMoveY: 0
      property real topRadius: root.first && place === 0 ? Tk.rounding.extraLarge : Tk.rounding.extraSmall
      property real lerp: 0
      function mix(a, b) { return a + (b - a) * lerp }

      width: ListView.view ? ListView.view.width : 0
      implicitHeight: row.implicitHeight + Tk.padding.medium * 2
      z: held || returnAnim.running ? 1 : 0
      Behavior on topRadius { Anim { type: "effects" } }

      states: State {
        name: "held"
        when: item.held
        PropertyChanges {
          item.lerp: 1
          placeholder.opacity: 0.1
          elevation.opacity: 1
          itemBg.color: Colours.palette.m3primaryContainer
          dragIcon.color: Colours.m3onPrimaryContainer
          label.color: Colours.m3onPrimaryContainer
        }
      }
      transitions: Transition {
        Anim { properties: "opacity,lerp"; type: "slowEffects" }
        PropertyAction { properties: "color" }
      }

      // Where it will land.
      Rectangle {
        id: placeholder
        anchors.fill: parent
        color: Colours.m3primary
        radius: Tk.rounding.extraSmall
        topLeftRadius: item.topRadius
        topRightRadius: item.topRadius
        opacity: 0
      }

      MouseArea {
        id: mouse
        anchors.fill: parent
        preventStealing: true
        onPressed: e => {
          returnAnim.stop()
          item.pressPos = Qt.point(e.x, e.y)
          item.pressIndex = item.place
          item.lastMoveY = item.y
          item.held = true
          content.x = Qt.binding(() => {
            const x = mouse.mouseX - item.pressPos.x
            return root.damp(Math.abs(x), Tk.padding.extraExtraLarge) * Math.sign(x)
          })
          content.y = Qt.binding(() => {
            // The row itself may have changed place since the pointer last moved.
            const y = mouse.mouseY - item.pressPos.y - (item.y - item.lastMoveY)
            const at = item.y + y, end = root.implicitHeight - item.implicitHeight
            if (at < 0) return y - at - root.damp(-at, Tk.padding.extraLarge)
            if (at > end) return y - at + end + root.damp(at - end, Tk.padding.extraLarge)
            return y
          })
        }
        onPositionChanged: e => {
          item.lastMoveY = item.y
          const other = root.itemAt(0, item.y + e.y)
          if (other && other !== item) visual.items.move(item.place, other.place)
        }
        onReleased: drop()
        onCanceled: drop()
        function drop() {
          content.x = content.x
          content.y = content.y
          returnAnim.start()
          item.held = false
          if (item.place !== item.pressIndex) root.itemMoved(item.pressIndex, item.place)
        }
      }
      Anim { id: returnAnim; target: content; properties: "x,y"; to: 0 }

      Item {
        id: content
        width: item.width
        height: item.height

        Elevation { id: elevation; anchors.fill: parent; radius: itemBg.radius; level: 3; opacity: 0 }
        Rectangle {
          id: itemBg
          anchors.fill: parent
          color: Colours.m3surfaceContainer
          radius: item.mix(Tk.rounding.extraSmall, Tk.rounding.large)
          topLeftRadius: item.mix(item.topRadius, Tk.rounding.large)
          topRightRadius: topLeftRadius
        }
        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.NoButton
          hoverEnabled: true
          cursorShape: mouse.pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
          Rectangle {
            anchors.fill: parent
            radius: itemBg.radius
            topLeftRadius: itemBg.topLeftRadius
            topRightRadius: itemBg.topRightRadius
            color: Colours.m3onSurface
            opacity: parent.containsMouse && !item.held ? 0.08 : 0
            Behavior on opacity { Anim { type: "effects" } }
          }
        }

        RowLayout {
          id: row
          anchors.fill: parent
          anchors.margins: Tk.padding.medium
          anchors.leftMargin: Tk.padding.largeIncreased
          anchors.rightMargin: Tk.padding.large
          spacing: Tk.spacing.medium

          MIcon {
            id: dragIcon
            text: "drag_indicator"
            size: Tk.iconSize.medium
            color: Qt.alpha(Colours.m3onSurfaceVariant, item.on ? 1 : 0.5)
            // The keyboard's way to drag: Left and Right on the handle move
            // the row up and down (NavCursor).
            property bool focused: false
            readonly property bool navTarget: root.count > 1
            function navActivate() {}
            function navAdjust(by) {
              const to = item.place + by
              if (to >= 0 && to < root.count) root.itemMoved(item.place, to)
            }
            FocusRing { target: dragIcon; innerRadius: Tk.rounding.extraSmall; shown: dragIcon.focused }
          }
          MText {
            id: label
            Layout.fillWidth: true
            text: root.labelFor(item.modelData)
            color: Qt.alpha(Colours.m3onSurface, item.on ? 1 : 0.5)
            elide: Text.ElideRight
          }
          MSwitch {
            cLayer: 2
            checked: item.on
            onToggled: on => root.itemToggled(item.modelData, on)
          }
          IconButton {
            visible: root.canRemove(item.modelData)
            type: "text"
            icon: "delete"
            iconFill: 0
            inactiveOnColour: Colours.m3error
            onClicked: root.itemRemoved(item.modelData)
          }
        }
      }
    }
  }

  add: Transition { Anim { property: "opacity"; from: 0; to: 1; type: "effects" } }
  remove: Transition { Anim { property: "opacity"; to: 0; type: "effects" } }
  move: Transition {
    Anim { property: "opacity"; to: 1; type: "effects" }
    Anim { property: "y" }
  }
  displaced: Transition {
    Anim { property: "opacity"; to: 1; type: "effects" }
    Anim { property: "y" }
  }
  Behavior on implicitHeight { Anim {} }
}
