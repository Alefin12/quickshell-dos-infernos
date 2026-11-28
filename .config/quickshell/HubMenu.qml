import QtQuick
import QtQuick.Layouts
import Quickshell

// Hub rendered inside the island: 50px tab column on the left, page on the right.
Item {
    id: menu
    property var radiusNumber: null
    property int currentTab: 0
    signal closeRequested()

    readonly property var tabs: [
        { label: "Connections",   glyph: "\uDB81\uDDA9" },   // wifi
        { label: "Notifications", glyph: "\uDB80\uDC9A" },   // bell
        { label: "Clipboard",     glyph: "\uDB80\uDD4D" }    // clipboard
    ]

    readonly property color bg: Qt.darker(Colors.md3.on_primary, 0.5)
    readonly property color fg: Colors.md3.primary

    implicitWidth: 400
    implicitHeight: 100 + 10

    RowLayout {
        anchors.fill: parent
        anchors.topMargin: 5
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.bottomMargin: 5
        spacing: 6

        // ---- left: menu selector (50px) ----
        ColumnLayout {

            Layout.maximumWidth: 40
            Layout.fillHeight: true
            spacing: 3

            Repeater {
                model: menu.tabs

                delegate: Rectangle {
                    id: tab
                    required property var modelData
                    required property int index
                    readonly property bool active: menu.currentTab === index
                    readonly property bool lit: active || tabArea.containsMouse

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: menu.radiusNumber
                    color: lit ? menu.fg : menu.bg
                    border.width: 3
                    border.color: lit ? menu.bg : menu.fg

                    Text {
                        anchors.centerIn: parent
                        text: tab.modelData.glyph
                        color: tab.lit ? menu.bg : menu.fg
                        font.pixelSize: 18
                    }
                    MouseArea {
                        id: tabArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: menu.currentTab = tab.index
                    }
                }
            }

        }

        // ---- right: page of the selected menu ----
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: menu.radiusNumber
            color: menu.fg
            border.width: 3
            border.color: menu.bg
            clip: true

            StackLayout {
                anchors.fill: parent
                anchors.margins: 10
                currentIndex: menu.currentTab

                // Connections (wifi / ethernet / bluetooth)
                ColumnLayout {
                    spacing: 6
                    Text { text: "Connections"; color: menu.bg; font.pixelSize: 13; font.bold: true }
                    Text { text: "Wi-Fi";       color: menu.bg; font.pixelSize: 12 }
                    Text { text: "Ethernet";    color: menu.bg; font.pixelSize: 12 }
                    Text { text: "Bluetooth";   color: menu.bg; font.pixelSize: 12 }
                    Item { Layout.fillHeight: true }
                }

                // Notifications
                ColumnLayout {
                    spacing: 6
                    Text { text: "Notifications"; color: menu.bg; font.pixelSize: 13; font.bold: true }
                    Text { text: "No notifications"; color: menu.bg; opacity: 0.6; font.pixelSize: 12 }
                    Item { Layout.fillHeight: true }
                }

                // Clipboard
                ColumnLayout {
                    spacing: 6
                    Text { text: "Clipboard"; color: menu.bg; font.pixelSize: 13; font.bold: true }
                    Text { text: "Clipboard history is empty"; color: menu.bg; opacity: 0.6; font.pixelSize: 12 }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}