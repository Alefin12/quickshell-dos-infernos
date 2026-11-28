import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick.Effects

Item {
    id: root
    readonly property bool isMenuOpen: island.activePopup === "volume"
    property var bar: null
    property var radiusNumber: null
        property bool recentlyChanged: false

    Timer {
        id: recentTimer
        interval: 1000
        onTriggered: root.recentlyChanged = false
    }
    Connections {
        target: volumeControl
        function onVolChanged() {
            root.recentlyChanged = true;
            recentTimer.restart();
        }
    }
    implicitWidth: volumeControl.implicitWidth
    implicitHeight: volumeControl.implicitHeight
    Layout.preferredWidth: volumeControl.implicitWidth
    Layout.preferredHeight: volumeControl.implicitHeight
    MouseArea {
            anchors.centerIn: volumeControl
            width: volumeControl.width
            height: volumeControl.height
            cursorShape: Qt.PointingHandCursor
            onClicked: island.togglePopup("volume", undefined, volumeControl)
        }



    RectangularShadow {
        anchors.fill: volumeControl
        offset.x: 0
        offset.y: 1
        radius: volumeControl.radius
        blur: 3
        spread: 2
        color: Qt.darker(Colors.md3.primary, 1.5)
    }

    Rectangle {
        id: volumeControl
        implicitWidth: childrenRect.width
        implicitHeight: 20
        color: Qt.darker(Colors.md3.on_primary, 0.5)
        radius: radiusNumber
        property var sink: Pipewire.defaultAudioSink
        readonly property bool ready: sink && sink.ready
        readonly property bool muted: ready && sink.audio.muted
        readonly property int vol: ready ? Math.round(sink.audio.volume * 100) : 0

        RowLayout {
            anchors.centerIn: parent
            Text {
                Layout.leftMargin: 10
                text: {
                    if (!volumeControl.ready)
                        return "-";
                    if (volumeControl.muted)
                        return "Muted";
                    return volumeControl.vol + "%";
                }
                font.pixelSize: 12
                color:Colors.md3.primary
            }

            Rectangle {
                Layout.preferredHeight: 2
                Layout.preferredWidth: volumeControl.vol / 1
                color: Colors.md3.primary
                Layout.rightMargin: 10
                Behavior on Layout.preferredWidth {
                    NumberAnimation { duration: 200; easing.type: Easing.OutCurve }
                }
            }

            PwObjectTracker {
                objects: [volumeControl.sink]
            }
        }

    }
}