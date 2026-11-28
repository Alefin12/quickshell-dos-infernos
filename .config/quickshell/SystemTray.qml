// SystemTray.qml
// System tray (StatusNotifierItem) widget for Quickshell.
// The context menu and tooltip are rendered by the island itself (see CenterIsland.qml);
// this file only draws the icons and tells the island what to show.

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

Item {
    id: root

    Layout.preferredWidth: row2.implicitWidth 
    Layout.preferredHeight: row2.implicitHeight
    visible: trayRepeater.count > 0
    property var radiusNumber: null
    property var bar: null
    readonly property bool isMenuOpen: island.activePopup === "tray"
    property int iconSize: 15
    property int itemSpacing: 8
    property int itemPadding: 5
    property bool hidePassiveItems: false
    property color hoverColor: Qt.rgba(1, 1, 1, 0.12)
    property color attentionColor: "#f38ba8"


RectangularShadow {
    anchors.fill: row2
    offset.x: 0
    offset.y: 1
    radius: row2.radius
    blur: 3
    spread: 2
    color: Qt.darker(Colors.md3.primary, 1.5)
}
    Rectangle{
        id: row2
        implicitHeight: 20
        implicitWidth: row.width + 25
        radius: radiusNumber
        color: Qt.darker(Colors.md3.on_primary, 0.5)

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: root.itemSpacing
        layoutDirection: Qt.LeftToRight
        Repeater {
            id: trayRepeater
            model: SystemTray.items
            delegate: Item {
                id: trayEntry

                required property SystemTrayItem modelData

                visible: !(root.hidePassiveItems && modelData.status === Status.Passive)
                Layout.preferredWidth: visible ? root.iconSize + root.itemPadding * 0.8 : 0
                Layout.preferredHeight: root.iconSize + root.itemPadding * 1

                Component.onDestruction: {
                    if (island.popupData === modelData)
                        island.closeMenu();
                    if (island.tipItem === modelData)
                        island.tipItem = null;
                }

                Rectangle {
                    anchors.fill: parent
                    radius: radiusNumber
                    color: "transparent"

                    border {
                        width: 0
                        color: mouseArea.containsMouse ? Colors.md3.primary : root.hoverColor
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }

                    }

                }

                IconImage {
                    id: icon

                    anchors.centerIn: parent
                    implicitSize: root.iconSize
                    asynchronous: false
                    source: trayEntry.modelData.icon
                }

                MultiEffect {
                    anchors.fill: icon
                    source: icon.backer
                    colorization: 1
                    colorizationColor: !mouseArea.containsMouse ? Colors.md3.primary : Colors.md3.on_secondary_fixed_variant
                }

                Rectangle {
                    visible: trayEntry.modelData.status === Status.NeedsAttention
                    width: 6
                    height: 6
                    radius: radiusNumber
                    color: root.attentionColor
                    anchors.right: icon.right
                    anchors.bottom: icon.bottom
                    anchors.rightMargin: -1
                    anchors.bottomMargin: -1

                    SequentialAnimation on opacity {
                        running: trayEntry.modelData.status === Status.NeedsAttention
                        loops: Animation.Infinite

                        NumberAnimation {
                            from: 1
                            to: 0.3
                            duration: 600
                        }

                        NumberAnimation {
                            from: 0.3
                            to: 1
                            duration: 600
                        }

                    }

                }

                MouseArea {
                    id: mouseArea

                    property var item: trayEntry.modelData

                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.LeftButton) {
                            if (item.onlyMenu)
                                island.togglePopup("tray", item, trayEntry);
                            else
                                item.activate();
                        } else if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate();
                        } else if (mouse.button === Qt.RightButton) {
                            if (item.hasMenu)
                                island.togglePopup("tray", item, trayEntry);
                        }
                    }
                    onEntered: {
                        if (!island.menuOpen)
                            island.tipItem = trayEntry.modelData;
                    }
                    onExited: {
                        if (island.tipItem === trayEntry.modelData)
                            island.tipItem = null;
                    }
                    onWheel: (wheel) => {
                        trayEntry.modelData.scroll(wheel.angleDelta.y, false);
                        wheel.accepted = true;
                    }
                }

            }

        }

    }
}

}