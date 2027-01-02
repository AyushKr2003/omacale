import QtQuick
import QtQuick.Controls
import "../.."
import "../../core/Emoji.js" as Emoji

// The fork's emoji picker (EmojiList.qml, EmojiPreview.qml): a grid, and under
// it a bar with the picked emoji, its name, skin tones and a heart. The
// categories are the launcher's own tabs, and the keys its search field's.
// Click inserts, Shift+click copies, middle click is the heart.
Item {
  id: root

  property string category: "all"
  property string query: ""
  signal picked(var item, bool copy)
  signal hovered(int index, var area, var event)

  readonly property var rows: EmojiService.rows(category, query)
  readonly property int count: rows.length
  readonly property int columns: Math.max(6, Math.floor(width / Tk.px(56)))
  readonly property var current: rows[grid.currentIndex] || null
  property alias currentIndex: grid.currentIndex

  function move(dx, dy) { grid.currentIndex = Emoji.step(grid.currentIndex, dx, dy, columns, count) }
  function page(dir) { move(0, dir * Math.max(1, Math.floor(grid.height / grid.cellHeight) - 1)) }
  function reset() { grid.currentIndex = count > 0 ? 0 : -1; grid.positionViewAtBeginning() }

  onCategoryChanged: reset()
  onQueryChanged: reset()
  onCountChanged: if (grid.currentIndex >= count || grid.currentIndex < 0) grid.currentIndex = count - 1 < 0 ? -1 : Math.max(0, Math.min(grid.currentIndex, count - 1))

  GridView {
    id: grid
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: bar.top
    anchors.bottomMargin: Tk.spacing.small
    clip: true
    model: root.rows
    cellWidth: Math.floor(width / root.columns)
    cellHeight: cellWidth
    boundsBehavior: Flickable.StopAtBounds
    highlightFollowsCurrentItem: false
    ScrollBar.vertical: MScrollBar { flickable: grid }
    highlight: Rectangle {
      x: grid.currentItem ? grid.currentItem.x + Tk.px(3) : 0
      y: grid.currentItem ? grid.currentItem.y + Tk.px(3) : 0
      width: grid.cellWidth - Tk.px(6)
      height: grid.cellHeight - Tk.px(6)
      radius: Tk.rounding.large
      color: Colours.m3primary
      opacity: 0.16
      Behavior on x { Anim { type: "fastSpatial" } }
      Behavior on y { Anim { type: "fastSpatial" } }
    }
    delegate: Item {
      id: cell
      required property var modelData
      required property int index
      width: grid.cellWidth
      height: grid.cellHeight
      Text {
        anchors.centerIn: parent
        text: EmojiService.shown(cell.modelData)
        textFormat: Text.PlainText
        color: Colours.m3onSurface
        font.pixelSize: Math.round(grid.cellWidth * 0.5)
      }
      MIcon {
        visible: EmojiService.isFavourite(cell.modelData)
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tk.px(5)
        text: "favorite"
        fill: 1
        size: Tk.iconSize.small * 0.7
        color: Colours.m3primary
      }
      MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: e => root.hovered(cell.index, area, e)
        onClicked: e => {
          if (e.button === Qt.MiddleButton) EmojiService.toggleFavourite(cell.modelData)
          else root.picked(cell.modelData, !!(e.modifiers & Qt.ShiftModifier))
        }
      }
    }
  }

  Rectangle {
    id: bar
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: Tk.px(54)
    radius: Tk.rounding.large
    color: Colours.m3surfaceContainerHigh

    Text {
      id: big
      anchors.left: parent.left
      anchors.leftMargin: Tk.padding.medium
      anchors.verticalCenter: parent.verticalCenter
      width: Tk.px(36)
      horizontalAlignment: Text.AlignHCenter
      text: EmojiService.shown(root.current)
      textFormat: Text.PlainText
      color: Colours.m3onSurface
      font.pixelSize: Tk.px(26)
    }
    MText {
      anchors.left: big.right
      anchors.leftMargin: Tk.spacing.medium
      anchors.right: tones.visible ? tones.left : heart.left
      anchors.rightMargin: Tk.spacing.medium
      anchors.verticalCenter: parent.verticalCenter
      text: root.current ? root.current.label : "Pick an emoji"
      color: root.current ? Colours.m3onSurface : Colours.m3onSurfaceVariant
      font.pointSize: Tk.body.medium
      elide: Text.ElideRight
    }
    Row {
      id: tones
      visible: !!root.current && root.current.tone
      anchors.right: heart.left
      anchors.rightMargin: Tk.spacing.small
      anchors.verticalCenter: parent.verticalCenter
      Repeater {
        model: EmojiService.toneSamples
        delegate: Item {
          id: tone
          required property string modelData
          required property int index
          width: Tk.px(28)
          height: Tk.px(32)
          Rectangle {
            anchors.fill: parent
            radius: Tk.rounding.small
            color: Colours.m3primary
            opacity: EmojiService.state.tone === tone.index ? 0.24 : toneArea.containsMouse ? 0.08 : 0
            Behavior on opacity { Anim { type: "effects" } }
          }
          Text {
            anchors.centerIn: parent
            text: tone.modelData
            textFormat: Text.PlainText
            color: Colours.m3onSurface
            font.pixelSize: Tk.px(17)
          }
          MouseArea {
            id: toneArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: EmojiService.setTone(tone.index)
          }
        }
      }
    }
    IconButton {
      id: heart
      anchors.right: parent.right
      anchors.rightMargin: Tk.padding.small
      anchors.verticalCenter: parent.verticalCenter
      enabled: !!root.current
      type: "text"
      icon: "favorite"
      padding: Tk.padding.small
      iconFill: EmojiService.isFavourite(root.current) ? 1 : 0
      inactiveOnColour: EmojiService.isFavourite(root.current) ? Colours.m3primary : Colours.m3onSurfaceVariant
      onClicked: EmojiService.toggleFavourite(root.current)
    }
  }
}
