import QtQuick

// Hosts whichever popup is active inside the island.
// To add a menu: create MyMenu.qml (set implicitWidth/implicitHeight),
// add a Component for it below, and add it to `registry`.
Item {
    id: area
    required property var host          // the island

    // what should be shown right now
    readonly property var wanted: host.activePopup !== ""
        ? registry[host.activePopup]
        : (host.tipItem !== null ? tooltipComp : null)

    // what is actually loaded: stays alive while the island shrinks
    property var shown: null
    // popup data frozen while the popup is closing
    property var shownData: null

    function syncData() {
        if (host.activePopup !== "")
            shownData = host.popupData;
    }
    function tryClear() {
        if (wanted === null && host.popupContentHeight <= 0.5)
            shown = null;
    }

    onWantedChanged: {
        if (wanted)
            shown = wanted;
        else
            tryClear();
    }

    Connections {
        target: area.host
        function onPopupContentHeightChanged() { area.tryClear(); }
        function onActivePopupChanged() { area.syncData(); }
        function onPopupDataChanged() { area.syncData(); }
    }

    readonly property real contentHeight: loader.item ? loader.item.implicitHeight : 0
    // tooltip never widens the island; a closing menu keeps its width until gone
    readonly property real contentWidth: loader.item && shown !== tooltipComp
        ? loader.item.implicitWidth : 0

    clip: true

    readonly property var registry: ({
        volume: volumeComp,
        calendar: calendarComp,
        tray: trayComp,
        launcher: launcherComp,
        media: mediaComp,
        hub: hubComp
    })

    Loader {
        id: loader
        anchors.fill: parent
        sourceComponent: area.shown
    }

    Component {
        id: volumeComp
        VolumeMenu { radiusNumber: area.host.mainRadiusNumber }
    }

    Component {
        id: calendarComp
        CalendarMenu { radiusNumber: area.host.mainRadiusNumber }
    }

    Component {
        id: launcherComp
        LauncherMenu {
            radiusNumber: area.host.mainRadiusNumber
            onCloseRequested: area.host.closeMenu()
        }
    }

    Component {
        id: trayComp
        TrayMenu {
            radiusNumber: area.host.mainRadiusNumber
            trayItem: area.shownData
            onCloseRequested: area.host.closeMenu()
        }
    }

    Component {
        id: tooltipComp
        TrayTooltip { }
    }

    Component {
        id: mediaComp
        MediaMenu {
            radiusNumber: area.host.mainRadiusNumber
            player: area.shownData
            onCloseRequested: area.host.closeMenu()
        }
    }
    Component {
        id: hubComp
        HubMenu {
            radiusNumber: area.host.mainRadiusNumber
            onCloseRequested: area.host.closeMenu()
        }
    }
} 