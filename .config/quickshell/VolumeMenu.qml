import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

// Rendered inside the island (no PopupWindow). Background comes from the island.
Item {
    id: menu
    property var radiusNumber: null
    readonly property int pillHeight: 28 + 5
    readonly property int appRowHeight: 44   // height of one application row
    readonly property int maxAppRows: 4      // rows shown before the list scrolls

    implicitWidth: 260
    implicitHeight: contentBackground.height 

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    // NOTE: verify isSink/isSource/isStream against your Quickshell version's Pipewire docs.
    // If input/output lists come up empty, console.log Pipewire.nodes.values to see the
    // actual property names available on PwNode in your install.
    readonly property var outputNodes: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream)
    readonly property var inputNodes: Pipewire.nodes.values.filter(n => !n.isSink && n.audio)
    readonly property var appStreams: Pipewire.nodes.values.filter(n => n.isStream)

    PwObjectTracker {
        objects: menu.outputNodes
            .concat(menu.inputNodes)
            .concat(menu.appStreams)
            .concat(menu.sink ? [menu.sink] : [])
            .concat(menu.source ? [menu.source] : [])
    }

    // Same look as a tray menu entry
    component Pill: Rectangle {
        property bool hovered: false
        readonly property color fg: hovered ? Qt.darker(Colors.md3.on_primary, 0.5) : Colors.md3.primary
        Layout.fillWidth: true
        radius: menu.radiusNumber
        color: hovered ? Colors.md3.primary : Qt.darker(Colors.md3.on_primary, 0.5)
        border.width: 3
        border.color: hovered ? Qt.darker(Colors.md3.on_primary, 0.5) : Colors.md3.primary
        Layout.leftMargin: 3
        Layout.rightMargin: 3
        Layout.topMargin: 3
        Layout.bottomMargin: 3
        
    }

    // Tray-style separator
    // Tray-style separator (always as wide as the column)
    component Separator: Item {
        Layout.fillWidth: true
        implicitHeight: 9
        Layout.bottomMargin: 5
        Layout.leftMargin: 50
        Layout.rightMargin: 50
        Layout.topMargin: 0
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            height: 3
            color: Qt.darker(Colors.md3.on_primary, 0.5)
        }
    }

    // Drag or scroll to change `target.audio.volume`
    component VolumeSlider: Rectangle {
        id: track
        property var target: null
        Layout.fillWidth: true
        Layout.preferredHeight: 4
        radius: menu.radiusNumber
        color: Qt.alpha(Colors.md3.primary, 0.3)

        Rectangle {
            width: track.width * (track.target && track.target.audio ? track.target.audio.volume : 0)
            height: parent.height
            radius: menu.radiusNumber
            color: Colors.md3.primary
        }

        MouseArea {
            anchors.fill: parent
            anchors.topMargin: -6
            anchors.bottomMargin: -6
            function setVol(x) {
                if (!track.target || !track.target.audio) return;
                track.target.audio.volume = Math.max(0, Math.min(1, x / track.width));
            }
            onPressed: (mouse) => setVol(mouse.x)
            onPositionChanged: (mouse) => { if (pressed) setVol(mouse.x) }
            onWheel: (wheel) => {
                if (!track.target || !track.target.audio) return;
                const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                track.target.audio.volume = Math.max(0, Math.min(1, track.target.audio.volume + step));
                wheel.accepted = true;
            }
        }
    }

    // Master volume row: mute icon + slider + percent
    component MasterRow: Pill {
        id: master
        property var node: null
        property string iconOn: ""
        property string iconMuted: ""
        Layout.preferredHeight: menu.pillHeight

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 8

            Text {
                text: master.node && master.node.audio && master.node.audio.muted ? master.iconMuted : master.iconOn
                color: master.fg
                font.pixelSize: 16
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    onClicked: if (master.node && master.node.audio) master.node.audio.muted = !master.node.audio.muted
                }
            }

            VolumeSlider { target: master.node }

            Text {
                text: master.node && master.node.audio ? Math.round(master.node.audio.volume * 100) + "%" : "-"
                color: master.fg
                font.pixelSize: 12
                Layout.preferredWidth: 32
                horizontalAlignment: Text.AlignRight
            }
        }
    }
    Rectangle{
    id: contentBackground
    anchors.centerIn: content
    implicitWidth: content.width + 12
    implicitHeight: content.height
    border{
    width: 0
    color: Colors.md3.primary
    }
    color: "transparent"}
    ColumnLayout {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 5
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        spacing: 0
        // ---- Output ----
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 0
            Layout.bottomMargin: 0
            text: "Output Device"
            color: Qt.darker(Colors.md3.on_primary, 0.5)
            font.pixelSize: 11
            font.bold: true
        }
        MasterRow { node: menu.sink; iconOn: "󱄠"; iconMuted: "󰸈" }

        Repeater {
            model: menu.outputNodes
            delegate: Pill {
                id: outPill
                hovered: outArea.containsMouse
                Layout.preferredHeight: menu.pillHeight

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 0

                    Text {
                        text: modelData === menu.sink ? "✓" : ""
                        color: outPill.fg
                        font.pixelSize: 12
                        Layout.preferredWidth: 12
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.description || modelData.nickname || modelData.name
                        color: outPill.fg
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: outArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Pipewire.defaultAudioSink = modelData
                }
            }
        }

        
Separator {}
        // ---- Input ----
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 0
            text: "Input Device"
            color: Qt.darker(Colors.md3.on_secondary, 0.6)
            font.pixelSize: 11
            font.bold: true
        }
        MasterRow { node: menu.source; iconOn: "󰍬"; iconMuted: "󰍮" }

        Repeater {
            model: menu.inputNodes
            delegate: Pill {
                id: inPill
                hovered: inArea.containsMouse
                Layout.preferredHeight: menu.pillHeight

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 0

                    Text {
                        text: modelData === menu.source ? "✓" : ""
                        color: inPill.fg
                        font.pixelSize: 12
                        Layout.preferredWidth: 12
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.description || modelData.nickname || modelData.name
                        color: inPill.fg
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: inArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Pipewire.defaultAudioSource = modelData
                }
            }
        }
        // ---- Per-application volume ----
        Separator { visible: menu.appStreams.length > 0 }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 0
            visible: menu.appStreams.length > 0
            text: "Applications"
            color: Qt.darker(Colors.md3.on_tertiary, 0.6)
            font.pixelSize: 11
            font.bold: true
        }

        ListView {
            id: appList
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(count, menu.maxAppRows) * menu.appRowHeight
            visible: count > 0
            model: menu.appStreams
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: appRow
                required property var modelData
                width: ListView.view.width
                height: menu.appRowHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    radius: menu.radiusNumber
                    color: Qt.darker(Colors.md3.on_primary, 0.6)
                    border.width: 3
                    border.color: Colors.md3.primary

                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: (appRow.modelData.properties["application.name"] || appRow.modelData.name)
                                  + (appRow.modelData.properties["media.name"]
                                     ? " | " + appRow.modelData.properties["media.name"] : "")
                            color: Colors.md3.primary
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }

                        VolumeSlider { target: appRow.modelData }
                    }
                }
            }
        }
    }
}