import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
 
// Rendered inside the island. Opened with island.togglePopup("media", player)
Item {
    id: menu
    property var radiusNumber: null
    property var player: null
    signal closeRequested()
 
    readonly property int pillHeight: 28
 
    implicitWidth: media.implicitWidth - 50
    implicitHeight: content.implicitHeight
 
    // player went away -> close
    onPlayerChanged: if (!player) closeRequested()
 
    readonly property real progress: player && player.lengthSupported && player.length > 0
        ? Math.max(0, Math.min(1, player.position / player.length)) : 0
 
    function fmt(s) {
        s = Math.max(0, Math.floor(s));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return m + ":" + (r < 10 ? "0" : "") + r;
    }
 
    // MPRIS position doesn't tick by itself
    Timer {
        interval: 500
        repeat: true
        running: menu.player !== null && menu.player.isPlaying && menu.player.positionSupported
        onTriggered: menu.player.positionChanged()
    }
 
    // Same look as the other menu pills
    component Pill: Rectangle {
        property bool hovered: false
        readonly property color bg: Qt.darker(Colors.md3.on_primary, 0.5)
        readonly property color fg: hovered ? bg : Colors.md3.primary
        Layout.fillWidth: true
        radius: menu.radiusNumber
        color: hovered ? Colors.md3.primary : bg
        border.width: 3
        border.color: hovered ? bg : Colors.md3.primary
        Layout.leftMargin: 3
        Layout.rightMargin: 3
        Layout.topMargin: 3
        Layout.bottomMargin: 3
    }
 
    component CtrlButton: Pill {
        id: btn
        property string glyph: ""
        property bool active: true
        signal clicked()
        hovered: btnArea.containsMouse && active
        opacity: active ? 1 : 0.4
        Layout.preferredHeight: menu.pillHeight
 
        Text {
            anchors.centerIn: parent
            text: btn.glyph
            color: btn.fg
            font.pixelSize: 16
        }
        MouseArea {
            id: btnArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: btn.active
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }
 
    ColumnLayout {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.topMargin: 5
        spacing: 0
 
        // ---- Track info ----
        Pill {
            id: info
            Layout.preferredHeight: 76
 
            RowLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 8
 
                Rectangle {
                    id: art
                    Layout.preferredWidth: 58
                    Layout.preferredHeight: 58
                    radius: menu.radiusNumber
                    color: "transparent"
                    border.width: 0
                    border.color: info.fg
                    clip: true
 
                    Image {
                        id: artImg
                        anchors.fill: parent
                        anchors.margins: 2
                        source: menu.player ? menu.player.trackArtUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: artImg.status !== Image.Ready
                        text: "\u266A"
                        color: info.fg
                        font.pixelSize: 22
                    }
                }
 
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 1
 
                    Text {
                        Layout.fillWidth: true
                        text: menu.player && menu.player.trackTitle ? menu.player.trackTitle : "Unknown title"
                        color: info.fg
                        font.pixelSize: 12
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: menu.player && menu.player.trackArtist ? menu.player.trackArtist : "Unknown artist"
                        color: info.fg
                        opacity: 0.8
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: menu.player ? menu.player.trackAlbum : ""
                        color: info.fg
                        opacity: 0.6
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }
                }
            }
        }
 
        // ---- Progress ----
        Pill {
            id: prog
            Layout.preferredHeight: 38
 
            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.topMargin: 6
                anchors.bottomMargin: 4
                spacing: 3
 
                Rectangle {
                    id: track
                    Layout.fillWidth: true
                    Layout.preferredHeight: 4
                    radius: menu.radiusNumber
                    color: Qt.alpha(Colors.md3.primary, 0.3)
 
                    Rectangle {
                        width: track.width * menu.progress
                        height: parent.height
                        radius: menu.radiusNumber
                        color: Colors.md3.primary
                    }
 
                    MouseArea {
                        anchors.fill: parent
                        anchors.topMargin: -6
                        anchors.bottomMargin: -6
                        enabled: menu.player !== null && menu.player.canSeek && menu.player.lengthSupported
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        function seek(x) {
                            if (!menu.player) return;
                            menu.player.position = Math.max(0, Math.min(1, x / track.width)) * menu.player.length;
                        }
                        onPressed: (mouse) => seek(mouse.x)
                        onPositionChanged: (mouse) => { if (pressed) seek(mouse.x) }
                    }
                }
 
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: menu.player ? menu.fmt(menu.player.position) : "0:00"
                        color: prog.fg
                        font.pixelSize: 10
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: menu.player && menu.player.lengthSupported ? menu.fmt(menu.player.length) : "--:--"
                        color: prog.fg
                        font.pixelSize: 10
                    }
                }
            }
        }
 
        // ---- Controls ----
        RowLayout {
            Layout.fillWidth: true
            spacing: 0
 
            CtrlButton {
                glyph: "\uDB81\uDCAE"   // skip previous
                active: menu.player !== null && menu.player.canGoPrevious
                onClicked: menu.player.previous()
            }
            CtrlButton {
                glyph: menu.player && menu.player.isPlaying ? "\uDB80\uDFE4" : "\uDB81\uDC0A"   // pause / play
                active: menu.player !== null && menu.player.canTogglePlaying
                onClicked: menu.player.togglePlaying()
            }
            CtrlButton {
                glyph: "\uDB81\uDCAD"   // skip next
                active: menu.player !== null && menu.player.canGoNext
                onClicked: menu.player.next()
            }
        }
    }
}