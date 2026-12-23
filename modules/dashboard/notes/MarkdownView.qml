import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../core/NotesModel.js" as M

// The fork's MarkdownNoteView.qml: a note's blocks (NotesModel.blocks), its
// bullets in M3 shapes. Inline markup is Text.MarkdownText's, through
// M.inline, which keeps HTML and images as text. Double click edits there.
FadeFlickable {
  id: root
  property string source
  property color accent: Colours.m3primary
  property bool tinted: false
  signal editAt(int at)

  readonly property color line: Qt.alpha(tinted ? accent : Colours.m3outlineVariant, 0.45)
  readonly property color well: tinted ? Qt.tint(Colours.m3surfaceContainerLowest, Qt.alpha(accent, 0.12)) : Colours.m3surfaceContainerLowest
  readonly property color bar: tinted ? Qt.tint(Colours.m3surfaceContainerHigh, Qt.alpha(accent, 0.22)) : Colours.m3surfaceContainerHigh

  fadeAmount: 0.08
  clip: true
  contentHeight: Math.max(height, col.implicitHeight + Tk.px(40))

  component Md: MText {
    property string md
    text: M.inline(md, String(Qt.alpha(root.accent, 1)))
    textFormat: Text.MarkdownText
    wrapMode: Text.Wrap
    font.pointSize: Tk.body.medium
    linkColor: root.accent
    onLinkActivated: url => { if (/^(https?|mailto):/i.test(url)) Qt.openUrlExternally(url) }
  }

  MouseArea {
    width: root.width
    height: root.contentHeight
    onDoubleClicked: root.editAt(root.source.length)
  }

  ColumnLayout {
    id: col
    width: root.width
    spacing: Tk.px(8)
    Repeater {
      model: M.blocks(root.source)
      Item {
        id: block
        required property var modelData
        Layout.fillWidth: true
        implicitHeight: part.item ? part.item.implicitHeight : 0
        MouseArea { anchors.fill: parent; onDoubleClicked: e => root.editAt(M.cursorIn(block.modelData, e.y / Math.max(1, height))) }
        Loader {
          id: part
          width: parent.width
          readonly property var b: block.modelData
          sourceComponent: ({ space: space, rule: rule, quote: quote, code: code, table: table, bullet: listItem, number: listItem })[b.type] || words
        }
      }
    }
  }

  Component { id: space; Item { implicitHeight: Tk.px(6) } }
  Component {
    id: rule
    Item {
      implicitHeight: Tk.px(16)
      Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: Colours.m3outlineVariant; opacity: 0.5 }
    }
  }
  Component {
    id: words
    Md {
      readonly property string kind: parent.b.type
      md: parent.b.text
      font.pointSize: kind === "h1" ? Tk.headline.small : kind === "h2" ? Tk.title.large : kind === "h3" ? Tk.title.medium : Tk.body.medium
      color: kind === "h3" ? Colours.m3onSurfaceVariant : Colours.m3onSurface
    }
  }
  Component {
    id: quote
    Rectangle {
      implicitHeight: quoteText.implicitHeight + Tk.px(8)
      radius: Tk.rounding.small
      color: Qt.alpha(root.accent, 0.08)
      Rectangle { width: Tk.px(3); height: parent.height; radius: width / 2; color: root.accent }
      Md {
        id: quoteText
        x: Tk.px(12)
        y: Tk.px(4)
        width: parent.width - Tk.px(20)
        md: parent.parent.b.text
        color: Colours.m3onSurfaceVariant
        axes: ({ "ROND": 25, "slnt": -8 })
      }
    }
  }
  Component {
    id: listItem
    RowLayout {
      readonly property var b: parent.b
      spacing: Tk.spacing.small
      MShape {
        Layout.alignment: Qt.AlignTop
        implicitSize: Tk.px(22)
        shape: parent.b.shape
        color: parent.b.type === "bullet" ? root.accent : root.tinted ? Qt.alpha(root.accent, 0.28) : Colours.m3secondaryContainer
        MText {
          anchors.centerIn: parent
          text: parent.parent.b.number || ""
          font.pointSize: Tk.label.small
          color: root.tinted ? root.accent : Colours.m3onSecondaryContainer
        }
      }
      Md { Layout.fillWidth: true; md: parent.b.text }
    }
  }
  Component {
    id: code
    Rectangle {
      id: codeBox
      readonly property string text: parent.b.text
      property bool copied: false
      implicitHeight: codeBar.height + codeText.implicitHeight + Tk.px(20)
      radius: Tk.rounding.medium
      color: root.well
      border.width: 1
      border.color: root.line
      Timer { id: codeTimer; interval: 1500; onTriggered: codeBox.copied = false }
      Rectangle {
        id: codeBar
        x: 1
        y: 1
        width: parent.width - 2
        height: Tk.px(30)
        topLeftRadius: codeBox.radius - 1
        topRightRadius: codeBox.radius - 1
        color: root.bar
        Row {
          x: Tk.px(12)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Tk.px(6)
          MIcon { anchors.verticalCenter: parent.verticalCenter; text: "terminal"; color: root.accent }
          MText { anchors.verticalCenter: parent.verticalCenter; text: "Code"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
        }
        IconButton {
          anchors.right: parent.right
          anchors.rightMargin: Tk.px(6)
          anchors.verticalCenter: parent.verticalCenter
          width: Tk.px(24)
          height: Tk.px(24)
          type: "text"
          iconSize: Tk.label.large
          icon: codeBox.copied ? "check" : "content_copy"
          onClicked: { Quickshell.clipboardText = codeBox.text; codeBox.copied = true; codeTimer.restart() }
        }
      }
      MText {
        id: codeText
        x: Tk.px(12)
        y: codeBar.height + Tk.px(10)
        width: parent.width - Tk.px(24)
        text: codeBox.text
        font.family: Tk.mono
        axes: ({})
        wrapMode: Text.WrapAnywhere
      }
    }
  }
  Component {
    id: table
    Rectangle {
      id: tableBox
      readonly property var b: parent.b
      readonly property real natural: b.widths.reduce((a, w) => a + Tk.px(w), 0)
      implicitHeight: rows.implicitHeight + 2
      radius: Tk.rounding.medium
      color: root.well
      border.width: 1
      border.color: root.line
      // Wider than the note: it scrolls sideways.
      MFlickable {
        anchors.fill: parent
        anchors.margins: 1
        clip: true
        flickableDirection: Flickable.HorizontalFlick
        interactive: contentWidth > width
        contentWidth: rows.width
        Column {
          id: rows
          width: Math.max(tableBox.width - 2, tableBox.natural)
          Repeater {
            model: [tableBox.b.head].concat(tableBox.b.rows)
            Rectangle {
              id: tableRow
              required property var modelData
              required property int index
              width: rows.width
              height: Tk.px(index === 0 ? 44 : 40)
              topLeftRadius: index === 0 ? tableBox.radius - 1 : 0
              topRightRadius: topLeftRadius
              color: index === 0 ? root.bar : index % 2 === 0 ? Qt.alpha(root.accent, 0.04) : "transparent"
              Rectangle { visible: tableRow.index < tableBox.b.rows.length; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: root.line; opacity: 0.6 }
              Row {
                Repeater {
                  model: tableRow.modelData
                  Md {
                    required property string modelData
                    required property int index
                    readonly property string align: tableBox.b.align[index]
                    width: Tk.px(tableBox.b.widths[index]) * rows.width / Math.max(1, tableBox.natural)
                    height: tableRow.height
                    leftPadding: Tk.px(16)
                    rightPadding: Tk.px(16)
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: align === "center" ? Text.AlignHCenter : align === "right" ? Text.AlignRight : Text.AlignLeft
                    md: modelData
                    color: tableRow.index === 0 ? root.accent : Colours.m3onSurface
                    weight: tableRow.index === 0 ? Font.DemiBold : Font.Normal
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
