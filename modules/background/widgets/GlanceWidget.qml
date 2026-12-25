import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../../../core/FocusMath.js" as F

// The fork's widgets/AtAGlanceWidget.qml, on Sys, NotesStore, FocusLedger
// and BtService. Its tagline is omitted.
Item {
  id: root
  property var card
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property string dayKey: Qt.formatDate(clock.date, "yyyy-MM-dd")
  readonly property var today: F.fromKey(dayKey)
  onDayKeyChanged: NotesStore.refresh()
  readonly property bool shown: !!card && !!card.host && card.host.shown && visible
  onShownChanged: if (shown) NotesStore.refresh()

  readonly property int hour: clock.date.getHours()
  readonly property string greeting: hour >= 5 && hour < 12 ? "Good morning" : hour >= 12 && hour < 17 ? "Good afternoon" : hour >= 17 && hour < 21 ? "Good evening" : "Good night"
  readonly property var player: Sys.recentPlayer
  readonly property bool hasMedia: !!player && (player.trackTitle || "") !== ""
  readonly property bool playing: hasMedia && !!player.isPlaying
  readonly property string artUrl: hasMedia && player.trackArtUrl ? player.trackArtUrl : ""
  readonly property int openTasks: NotesStore.active.length
  readonly property string tasksText: openTasks === 0 ? "All caught up" : openTasks + (openTasks === 1 ? " task open" : " tasks open")
  readonly property var nextCd: {
    const list = F.byDate(FocusLedger.countdowns, today).filter(c => F.daysUntil(c.date, today) >= 0)
    return list.length ? list[0] : null
  }
  readonly property int nextDays: nextCd ? F.daysUntil(nextCd.date, today) : 0
  readonly property string cdText: !nextCd ? "" : nextCd.title + " · " + (nextDays === 0 ? "today" : "in " + nextDays + (nextDays === 1 ? " day" : " days"))
  readonly property var opts: card && card.entry && card.entry.options ? card.entry.options : ({})
  readonly property bool showWeather: opts.showWeather !== false
  readonly property var btDev: {
    if (opts.showBluetooth === false) return null
    const list = BtService.devices || []
    return list.find(d => d && d.connected && d.batteryAvailable) || null
  }
  readonly property int btPct: btDev ? Math.round((btDev.battery || 0) * 100) : 0

  component Line: MText { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; maximumLineCount: 1; font.pointSize: root.card.pt(Tk.label.small) }
  component DayBadge: MShape {
    property real side: 26
    implicitSize: root.card.px(side)
    shape: "sunny"
    color: root.card.tone(Colours.m3primaryContainer)
    MText {
      anchors.centerIn: parent
      text: root.today.getDate()
      font.pointSize: root.card.pt(Tk.label.small)
      weight: Font.Bold
      color: Colours.m3onPrimaryContainer
    }
  }
  component BtChip: Rectangle {
    visible: !!root.btDev
    Layout.maximumWidth: root.card.px(84)
    implicitWidth: Math.min(Layout.maximumWidth, btRow.implicitWidth + root.card.px(12))
    implicitHeight: root.card.px(22)
    radius: height / 2
    color: root.card.tone(Colours.m3secondaryContainer)
    Row {
      id: btRow
      anchors.centerIn: parent
      spacing: root.card.px(3)
      MIcon { anchors.verticalCenter: parent.verticalCenter; text: Sys.bluetoothIcon(root.btDev ? root.btDev.icon : ""); size: root.card.pt(Tk.iconSize.small); color: Colours.m3onSecondaryContainer }
      MText { anchors.verticalCenter: parent.verticalCenter; text: root.btPct + "%"; font.pointSize: root.card.pt(Tk.label.small); color: Colours.m3onSecondaryContainer }
    }
  }

  Loader {
    anchors.fill: parent
    anchors.margins: root.card ? root.card.pad : 0
    sourceComponent: !root.card ? null : root.card.size === "2x2" ? big : root.card.size === "1x3" ? strip : wide
  }

  Component {
    id: wide
    RowLayout {
      spacing: root.card.px(12)
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        spacing: root.card.px(3)
        RowLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.card.px(6)
          DayBadge { side: 24 }
          Line { text: Qt.formatDate(root.today, "ddd, MMM d"); font.pointSize: root.card.pt(Tk.label.medium); weight: Font.DemiBold; color: Colours.m3primary }
        }
        Line { text: root.greeting; font.pointSize: root.card.pt(Tk.title.medium); weight: Font.Bold }
        Line {
          text: root.hasMedia ? "♪ " + root.player.trackTitle : root.nextCd ? root.cdText : root.tasksText
          font.pointSize: root.card.pt(Tk.body.small)
          color: Colours.m3onSurfaceVariant
        }
      }
      Rectangle {
        visible: root.showWeather
        Layout.preferredWidth: root.card.px(92)
        Layout.fillHeight: true
        radius: Tk.rounding.extraLarge
        color: root.card.inner
        border.width: 1
        border.color: root.card.innerRim
        ColumnLayout {
          anchors.centerIn: parent
          width: Math.max(0, parent.width - root.card.px(12))
          spacing: 1
          MIcon { Layout.alignment: Qt.AlignHCenter; text: Sys.weatherIcon; size: root.card.pt(Tk.iconSize.large); color: Colours.m3primary }
          Line {
            horizontalAlignment: Text.AlignHCenter
            text: Sys.temp
            font.family: Tk.clock
            font.pointSize: root.card.pt(Tk.font(18))
            axes: ({})
            weight: Font.Bold
          }
          Line {
            horizontalAlignment: Text.AlignHCenter
            text: root.btDev ? root.btPct + "% BT" : Sys.weatherDesc
            color: Colours.m3onSurfaceVariant
          }
        }
      }
    }
  }

  Component {
    id: big
    ColumnLayout {
      spacing: root.card.px(8)
      RowLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: root.card.px(8)
        DayBadge { side: 32 }
        ColumnLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: 0
          Line { text: Qt.formatDate(root.today, "dddd, MMM d"); font.pointSize: root.card.pt(Tk.label.medium); weight: Font.DemiBold; color: Colours.m3primary }
          Line { text: root.tasksText; color: Colours.m3onSurfaceVariant }
        }
        BtChip {}
      }
      Line { text: root.greeting; font.pointSize: root.card.pt(Tk.headline.small); weight: Font.Bold }
      Rectangle {
        visible: !!root.nextCd
        Layout.fillWidth: true
        implicitHeight: root.card.px(32)
        radius: height / 2
        color: root.card.innerStrong
        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: root.card.px(10)
          anchors.rightMargin: root.card.px(10)
          spacing: root.card.px(6)
          MIcon { text: "event_upcoming"; size: root.card.pt(Tk.iconSize.small); color: Colours.m3primary }
          Line { text: root.cdText; font.pointSize: root.card.pt(Tk.label.medium); weight: Font.Medium }
        }
      }
      Item { Layout.fillHeight: true }
      Rectangle {
        visible: root.hasMedia
        Layout.fillWidth: true
        implicitHeight: root.card.px(50)
        radius: Tk.rounding.large
        color: root.card.inner
        border.width: 1
        border.color: root.card.innerRim
        RowLayout {
          anchors.fill: parent
          anchors.margins: root.card.px(7)
          spacing: root.card.px(8)
          CoverArt {
            Layout.preferredWidth: root.card.px(36)
            Layout.preferredHeight: root.card.px(36)
            source: root.artUrl
            playing: root.shown && root.playing && !GameMode.enabled
          }
          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0
            Line { text: root.player ? (root.player.trackTitle || "") : ""; font.pointSize: root.card.pt(Tk.label.medium); weight: Font.DemiBold }
            Line { text: root.player ? (root.player.trackArtist || "") : ""; color: Colours.m3onSurfaceVariant }
          }
          IconButton {
            type: "tonal"
            icon: root.playing ? "pause" : "play_arrow"
            iconSize: root.card.pt(Tk.iconSize.small)
            padding: root.card.px(5)
            disabled: !root.card.locked || !root.player || !root.player.canTogglePlaying
            onClicked: if (root.player) root.player.togglePlaying()
          }
        }
      }
      Rectangle {
        visible: root.showWeather
        Layout.fillWidth: true
        implicitHeight: root.card.px(52)
        radius: Tk.rounding.large
        color: root.card.inner
        border.width: 1
        border.color: root.card.innerRim
        RowLayout {
          anchors.fill: parent
          anchors.margins: root.card.px(8)
          spacing: root.card.px(10)
          MShape {
            implicitSize: root.card.px(34)
            shape: "cookie6"
            color: root.card.tone(Colours.m3primaryContainer)
            MIcon { anchors.centerIn: parent; text: Sys.weatherIcon; size: root.card.pt(Tk.iconSize.medium); color: Colours.m3onPrimaryContainer }
          }
          MText { text: Sys.temp; font.family: Tk.clock; font.pointSize: root.card.pt(Tk.font(21)); axes: ({}); weight: Font.Bold }
          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0
            Line { text: Sys.weatherDesc; font.pointSize: root.card.pt(Tk.label.medium); weight: Font.Medium }
            Line { visible: Sys.city !== ""; text: Sys.city; color: Colours.m3onSurfaceVariant }
          }
        }
      }
    }
  }

  Component {
    id: strip
    RowLayout {
      spacing: root.card.px(14)
      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        spacing: root.card.px(4)
        RowLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          spacing: root.card.px(8)
          DayBadge { side: 32 }
          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0
            Line { text: Qt.formatDate(root.today, "dddd, MMMM d"); font.pointSize: root.card.pt(Tk.label.medium); weight: Font.DemiBold; color: Colours.m3primary }
            Line { text: !root.nextCd ? root.tasksText : (root.openTasks ? root.openTasks + " open · " : "") + root.cdText; color: Colours.m3onSurfaceVariant }
          }
          BtChip {}
        }
        Line { text: root.greeting; font.pointSize: root.card.pt(Tk.headline.small); weight: Font.Bold }
        Line {
          visible: root.hasMedia
          text: root.hasMedia ? "♪ " + root.player.trackTitle + (root.player.trackArtist ? " — " + root.player.trackArtist : "") : ""
          font.pointSize: root.card.pt(Tk.body.small)
          color: Colours.m3onSurfaceVariant
        }
      }
      Rectangle {
        visible: root.showWeather
        Layout.preferredWidth: root.card.px(194)
        Layout.fillHeight: true
        radius: Tk.rounding.extraLarge
        color: root.card.inner
        border.width: 1
        border.color: root.card.innerRim
        RowLayout {
          anchors.fill: parent
          anchors.margins: root.card.px(12)
          spacing: root.card.px(10)
          MShape {
            implicitSize: root.card.px(42)
            shape: "cookie6"
            color: root.card.tone(Colours.m3primaryContainer)
            MIcon { anchors.centerIn: parent; text: Sys.weatherIcon; size: root.card.pt(Tk.iconSize.large); color: Colours.m3onPrimaryContainer }
          }
          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0
            Line { text: Sys.temp; font.family: Tk.clock; font.pointSize: root.card.pt(Tk.font(23)); axes: ({}); weight: Font.Bold }
            Line { text: Sys.weatherDesc + (Sys.city ? " · " + Sys.city : ""); color: Colours.m3onSurfaceVariant }
          }
        }
      }
    }
  }
}
