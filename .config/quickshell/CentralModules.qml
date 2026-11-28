import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

Loader {
    id: central
        property bool menuOpen: item ? item.menuOpen : false
    property bool settled: item ? item.settled : true
    property var secondRadiusNumber: null

    active: true

sourceComponent: RowLayout {
    id: modules
        property bool menuOpen: sysTray.isMenuOpen || volumeIcon.isMenuOpen
    // true once the volume + tray section has finished growing to its target
    readonly property bool settled: !expandedModules.pendingRetarget
        && !growAnim.running
        && Math.abs(expandedModules.shownWidth - expandedModules.computeTarget()) < 0.5
        

    RowLayout {
        id: workrow
        Workspacesbak { id: workL; radiusNumber: secondRadiusNumber;Layout.leftMargin: 0}
        Workspaces { id: workR; radiusNumber: secondRadiusNumber; Layout.leftMargin: 0}
        Layout.rightMargin: 0
    }
    SimpleVerticalSeparator{
            width: 2; height: 15
            Layout.rightMargin: 5; Layout.leftMargin: 8
            radiusNumber: secondRadiusNumber
        }

    RowLayout {
        id: expandedModules
        clip: true
        property int shadowPadding: 10

        readonly property real naturalWidth: volumeIcon.width + sysTray.width
        readonly property real fullWidth: naturalWidth + 30        // volume + tray
        readonly property real volOnlyWidth: volumeIcon.width + 18 // volume pill alone

        // 0 = hidden, 1 = volume pill fully shown
        readonly property real progress: volOnlyWidth > 0
            ? Math.max(0, Math.min(1, Layout.preferredWidth / volOnlyWidth)) : 0
        // 0 = tray hidden, 1 = tray fully shown
        readonly property real trayProgress: fullWidth > volOnlyWidth
            ? Math.max(0, Math.min(1, (Layout.preferredWidth - volOnlyWidth) / (fullWidth - volOnlyWidth))) : 1

        // 0 = hidden, 1 = volume pill only (recent volume change), 2 = volume + tray
        readonly property int mode: island.expanded ? 2 : (volumeIcon.recentlyChanged ? 1 : 0)

        function computeTarget() {
            if (mode === 2 || modulesChanger.currentIndex === 1)
                return fullWidth;
            return mode === 1 ? volOnlyWidth : 0;
        }

        // only ever assigned imperatively (by growAnim or a snap), never bound
        property real shownWidth: 0

        // a retarget requested while the page slide is running; played when the slide ends
        property bool pendingRetarget: false

        function retarget() {
            pendingRetarget = false;
            growAnim.stop();
            growAnim.from = shownWidth;
            growAnim.to = computeTarget();
            growAnim.start();
        }

        Layout.alignment: Qt.AlignCenter
        // -5 cancels the RowLayout spacing when hidden, -7 when shown
        Layout.leftMargin: -5 - 2 * progress
        Layout.minimumWidth: 0
        Layout.preferredWidth: shownWidth
        Layout.preferredHeight: Math.max(volumeIcon.implicitHeight, sysTray.implicitHeight) + shadowPadding * 2
        opacity: progress

        Component.onCompleted: shownWidth = computeTarget()

        // hide / volume-only / expanded changes -> animate, but not while sliding
        onModeChanged: {
            if (modulesChanger.sliding)
                pendingRetarget = true;
            else
                retarget();
        }

        Connections {
            target: modulesChanger
            // page switch: hold the current width, animate once the slide is over
            function onCurrentIndexChanged() {
                expandedModules.pendingRetarget = true;
            }
            function onSlidingChanged() {
                if (!modulesChanger.sliding && expandedModules.pendingRetarget)
                    expandedModules.retarget();
            }
        }

        // content resizing snaps, never animates
        onFullWidthChanged: { if (!growAnim.running && !pendingRetarget) shownWidth = computeTarget(); }
        onVolOnlyWidthChanged: { if (!growAnim.running && !pendingRetarget) shownWidth = computeTarget(); }

        NumberAnimation {
            id: growAnim
            target: expandedModules
            property: "shownWidth"
            duration: 250
            easing.type: Easing.OutCubic
        }

        // fixed left pad, so Volume stays put while the tray grows out to its right
        Item { Layout.preferredWidth: 4 }
        Volume {
            id: volumeIcon
            Layout.alignment: Qt.AlignCenter
            Layout.minimumWidth: implicitWidth
            bar: root
            radiusNumber: secondRadiusNumber
        }
        SimpleVerticalSeparator {
            id: hubSeparator
            width: 5
            Layout.rightMargin: 2
            Layout.leftMargin: 2
            radiusNumber: secondRadiusNumber
            opacity: expandedModules.trayProgress

            MouseArea {
                anchors.fill: parent
                anchors.leftMargin: -2
                anchors.rightMargin: -2
                anchors.topMargin: -8
                anchors.bottomMargin: -8
                enabled: expandedModules.trayProgress > 0.5
                cursorShape: Qt.PointingHandCursor
                onClicked: island.togglePopup("hub", undefined, hubSeparator)
            }
        }
        SystemTray {
            id: sysTray
            bar: root
            Layout.alignment: Qt.AlignCenter
            Layout.minimumWidth: implicitWidth
            radiusNumber: secondRadiusNumber
            opacity: expandedModules.trayProgress
        }
        Item { Layout.fillWidth: true }
    }
    SimpleVerticalSeparator {
        id: secondSeparator
        readonly property real p: expandedModules.progress
        Layout.preferredWidth: 2 * p
        Layout.preferredHeight: 15 * p
        Layout.minimumHeight: 0
        Layout.minimumWidth: 0
        Layout.leftMargin: 5
        Layout.rightMargin: 8 * p
        opacity: p
        radiusNumber: secondRadiusNumber
        visible: expandedModules.opacity > 0.1

    }
    RowLayout {
        Layout.alignment: Qt.AlignRight
        Layout.leftMargin: 0
        Clock { id: clock; radiusNumber: secondRadiusNumber}
    }
}

}