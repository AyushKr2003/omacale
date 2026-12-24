import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/TabOrder.js" as TabOrder

// Settings › Dashboard › Tabs: one row per tab with its toggle and up / down
// reorder buttons (dashboard.tabOrder, dashboard.tabs.*), matching SessionButtons.
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last

  readonly property var cfg: Config.o.dashboard
  readonly property var order: TabOrder.order(cfg.tabOrder)
  readonly property var info: ({
    dashboard: { label: "Dashboard", icon: "dashboard" },
    media: { label: "Media", icon: "queue_music" },
    performance: { label: "Performance", icon: "speed" },
    weather: { label: "Weather", icon: "cloud" },
    focus: { label: "Focus", icon: "timer", subtext: "The focus timer, study history, countdowns and screen time" },
    notes: { label: "Notes", icon: "edit_note", subtext: "Notes in Markdown, to-dos and daily habits" }
  })
  readonly property bool modified: {
    if (Array.from(cfg.tabOrder).join() !== TabOrder.IDS.join()) return true
    for (let i = 0; i < TabOrder.IDS.length; i++) {
      const id = TabOrder.IDS[i]
      if (!!cfg.tabs[id] !== TabOrder.DEFAULTS[id]) return true
    }
    return false
  }

  function setShown(id, on) { Config.set("dashboard.tabs." + id, on) }
  function move(id, by) { Config.set("dashboard.tabOrder", TabOrder.moved(cfg.tabOrder, id, by)) }

  spacing: Tk.spacing.extraSmall / 2

  Repeater {
    id: rep
    model: root.order

    ConnectedRect {
      id: item
      required property string modelData
      required property int index
      readonly property var meta: root.info[modelData]
      readonly property bool on: !!root.cfg.tabs[modelData]
      Layout.fillWidth: true
      first: index === 0
      last: index === rep.count - 1
      implicitHeight: rl.implicitHeight + Tk.padding.medium * 2

      StateLayer { onClicked: root.setShown(item.modelData, !item.on) }
      RowLayout {
        id: rl
        anchors.fill: parent
        anchors.margins: Tk.padding.medium
        anchors.leftMargin: Tk.padding.largeIncreased
        anchors.rightMargin: Tk.padding.largeIncreased
        spacing: Tk.spacing.medium
        MIcon {
          text: item.meta.icon
          size: Tk.iconSize.medium
          fill: 1
          color: item.on ? Colours.m3onSurface : Colours.m3outline
        }
        RowLabel {
          Layout.fillWidth: true
          text: item.meta.label
          subtext: item.meta.subtext || ""
        }
        IconButton {
          type: "text"
          icon: "arrow_upward"
          iconSize: Tk.iconSize.small
          disabled: item.index === 0
          onClicked: root.move(item.modelData, -1)
        }
        IconButton {
          type: "text"
          icon: "arrow_downward"
          iconSize: Tk.iconSize.small
          disabled: item.index === rep.count - 1
          onClicked: root.move(item.modelData, 1)
        }
        MSwitch {
          checked: item.on
          onToggled: c => root.setShown(item.modelData, c)
        }
      }
    }
  }

  IconTextButton {
    Layout.alignment: Qt.AlignRight
    Layout.topMargin: Tk.spacing.small
    visible: root.modified
    type: "text"
    icon: "restart_alt"
    text: "Reset"
    onClicked: {
      Config.set("dashboard.tabOrder", TabOrder.IDS)
      for (let i = 0; i < TabOrder.IDS.length; i++) {
        const id = TabOrder.IDS[i]
        Config.set("dashboard.tabs." + id, TabOrder.DEFAULTS[id])
      }
    }
  }
}
