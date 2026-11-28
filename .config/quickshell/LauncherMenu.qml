import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

// App launcher rendered inside the island.
Item {
    id: menu
    property var radiusNumber: null
    signal closeRequested()

    readonly property int rowHeight: 35
    readonly property int maxRows: 5
    readonly property color bg: modulesChanger.currentIndex === 1 ? Colors.md3.primary : Qt.darker(Colors.md3.on_primary, 0.5)
    readonly property color fg: modulesChanger.currentIndex === 1 ? Qt.darker(Colors.md3.on_primary, 0.5) : Colors.md3.primary

    implicitWidth: 340
    implicitHeight: column.implicitHeight + 10

    function score(a, q) {
        const n = (a.name || "").toLowerCase();
        if (n.startsWith(q)) return 3;
        if (n.indexOf(q) >= 0) return 2;
        const extra = ((a.genericName || "") + " "
                       + (a.keywords ? Array.from(a.keywords).join(" ") : "") + " "
                       + (a.comment || "")).toLowerCase();
        return extra.indexOf(q) >= 0 ? 1 : 0;
    }

    readonly property var results: {
        const q = search.text.trim().toLowerCase();
        const apps = DesktopEntries.applications.values.filter(a => !a.noDisplay);
        if (q === "")
            return apps.sort((a, b) => a.name.localeCompare(b.name));
        return apps
            .map(a => ({ app: a, s: menu.score(a, q) }))
            .filter(o => o.s > 0)
            .sort((a, b) => b.s - a.s || a.app.name.localeCompare(b.app.name))
            .map(o => o.app);
    }

    function launch(i) {
        const a = results[i];
        if (!a) return;
        a.execute();
        closeRequested();
    }

    Component.onCompleted: search.forceActiveFocus()

    ColumnLayout {
        id: column
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 15
        spacing: 10

        // ---- Search field ----
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 25
            radius: menu.radiusNumber
            color: menu.fg
            border.width: 3
            border.color: menu.bg
            Layout.leftMargin: 80
            Layout.rightMargin: 80
            Layout.topMargin: 0
            TextInput {
                id: search
                anchors.fill: parent
                anchors.leftMargin: 0
                anchors.rightMargin: 0
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment:TextInput.AlignHCenter
                color: menu.bg
                selectionColor: menu.bg
                selectedTextColor: menu.fg
                font.pixelSize: 12
                clip: true
                focus: true
                cursorDelegate: Rectangle{
                    color: "transparent"
                    width: 1
                    height: 1
                }
                onTextChanged: list.currentIndex = 0

                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Down) {
                        list.currentIndex = Math.min(list.currentIndex + 1, list.count - 1);
                        e.accepted = true;
                    } else if (e.key === Qt.Key_Up) {
                        list.currentIndex = Math.max(list.currentIndex - 1, 0);
                        e.accepted = true;
                    } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                        menu.launch(list.currentIndex);
                        e.accepted = true;
                    } else if (e.key === Qt.Key_Escape) {
                        menu.closeRequested();
                        e.accepted = true;
                    }
                }

                Text {
                    anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment:TextInput.AlignHCenter
                    visible: search.text.length === 0
                    text: "Search apps…"
                    color: menu.bg
                    opacity: 0.5
                    font.pixelSize: 12
                }
            }
        }

        // ---- Results ----
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.leftMargin: 5
            Layout.rightMargin: 5
            Layout.topMargin: 0
            Layout.preferredHeight: Math.min(count, menu.maxRows) * menu.rowHeight
            model: menu.results
            clip: true
            currentIndex: 0
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool current: ListView.isCurrentItem

                width: ListView.view.width
                height: menu.rowHeight
                radius: menu.radiusNumber
                color: current ? menu.fg : menu.bg
                border.width: 3
                border.color: current ? menu.bg : menu.fg


                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 30
                    anchors.rightMargin: 8
                    spacing: 8

                    IconImage {
                        implicitSize: 18
                        source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                    }
                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        color: row.current ? menu.bg : menu.fg
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: list.currentIndex = row.index
                    onClicked: menu.launch(row.index)
                }
            }
        }
    }
}