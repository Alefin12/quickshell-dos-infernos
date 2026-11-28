import QtQuick
import QtQuick.Layouts
import Quickshell

// Rendered inside the island (no PopupWindow). Background comes from the island.
Item {
    id: menu
    property var radiusNumber: null
    property int firstDayOfWeek: 0          // 0 = Sunday, 1 = Monday

    readonly property date today: new Date()
    readonly property date todayMid: new Date(today.getFullYear(), today.getMonth(), today.getDate())
    property int year: today.getFullYear()
    property int month: today.getMonth()
    property date selected: new Date(today.getFullYear(), today.getMonth(), today.getDate())

    readonly property int startOffset: (new Date(year, month, 1).getDay() - firstDayOfWeek + 7) % 7

    implicitWidth: 260
    implicitHeight: content.implicitHeight

    onMonthChanged: fade.restart()
    onYearChanged: fade.restart()

    function shiftMonth(delta) {
        const d = new Date(year, month + delta, 1);
        year = d.getFullYear();
        month = d.getMonth();
    }
    function shiftYear(delta) {
        year = year + delta;
    }
    function goToday() {
        year = today.getFullYear();
        month = today.getMonth();
        selected = new Date(todayMid);
    }
    function isoWeek(d) {
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate());
        t.setDate(t.getDate() - ((t.getDay() + 6) % 7) + 3);
        const first = new Date(t.getFullYear(), 0, 4);
        return 1 + Math.round(((t - first) / 86400000 - 3 + ((first.getDay() + 6) % 7)) / 7);
    }
    function dayOfYear(d) {
        return Math.round((d - new Date(d.getFullYear(), 0, 0)) / 86400000);
    }
    function relative(d) {
        const n = Math.round((d - todayMid) / 86400000);
        if (n === 0) return "Today";
        if (n === 1) return "Tomorrow";
        if (n === -1) return "Yesterday";
        return n > 0 ? "in " + n + " days" : Math.abs(n) + " days ago";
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
    }

    component NavButton: Pill {
        id: nav
        property string label: ""
        signal clicked()
        hovered: navArea.containsMouse
        Layout.fillWidth: false
        Layout.preferredWidth: 26
        Layout.preferredHeight: 28

        Text {
            anchors.centerIn: parent
            text: nav.label
            color: nav.fg
            font.pixelSize: 14
        }
        MouseArea {
            id: navArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nav.clicked()
        }
    }

    ColumnLayout {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 5
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 0

        // ---- Header: «  ‹  Month Year  ›  » ----
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            NavButton { label: "\u00AB"; onClicked: menu.shiftYear(-1) }
            NavButton { label: "\u2039"; onClicked: menu.shiftMonth(-1) }

            Pill {
                id: titlePill
                hovered: titleArea.containsMouse
                Layout.preferredHeight: 28

                Text {
                    anchors.centerIn: parent
                    text: Qt.locale().monthName(menu.month) + " " + menu.year
                    color: titlePill.fg
                    font.pixelSize: 12
                }
                MouseArea {
                    id: titleArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: menu.goToday()
                }
            }

            NavButton { label: "\u203A"; onClicked: menu.shiftMonth(1) }
            NavButton { label: "\u00BB"; onClicked: menu.shiftYear(1) }
        }

        // ---- Day grid ----
        Pill {
            Layout.preferredHeight: grid.implicitHeight + 12

            GridLayout {
                id: grid
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 6
                columns: 7
                columnSpacing: 0
                rowSpacing: 0

                NumberAnimation {
                    id: fade
                    target: grid
                    property: "opacity"
                    from: 0.3
                    to: 1
                    duration: 180
                    easing.type: Easing.OutCubic
                }

                // weekday names (click one to make it the first day of the week)
                Repeater {
                    model: 7
                    delegate: Item {
                        id: head
                        readonly property int dow: (menu.firstDayOfWeek + index) % 7
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22

                        Text {
                            anchors.centerIn: parent
                            text: Qt.locale().dayName(head.dow, Locale.ShortFormat).substring(0, 2)
                            color: Colors.md3.primary
                            opacity: headArea.containsMouse ? 1 : 0.6
                            font.pixelSize: 10
                            font.bold: true
                        }
                        MouseArea {
                            id: headArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: menu.firstDayOfWeek = head.dow
                        }
                    }
                }

                // 6 weeks x 7 days
                Repeater {
                    model: 42
                    delegate: Item {
                        id: cell
                        readonly property var d: new Date(menu.year, menu.month, 1 - menu.startOffset + index)
                        readonly property bool inMonth: d.getMonth() === menu.month
                        readonly property bool isToday: d.getTime() === menu.todayMid.getTime()
                        readonly property bool isSelected: d.getTime() === menu.selected.getTime()

                        Layout.fillWidth: true
                        Layout.preferredHeight: 24

                        Rectangle {
                            anchors.centerIn: parent
                            width: 22
                            height: 22
                            radius: menu.radiusNumber
                            color: cell.isToday ? Colors.md3.primary
                                 : cellArea.containsMouse ? Qt.alpha(Colors.md3.primary, 0.25)
                                 : "transparent"
                            border.width: cell.isSelected ? 2 : 0
                            border.color: cell.isToday ? Qt.darker(Colors.md3.on_primary, 0.6) : Colors.md3.primary
                        }

                        Text {
                            anchors.centerIn: parent
                            text: cell.d.getDate()
                            color: cell.isToday ? Colors.md3.on_secondary_fixed_variant : Colors.md3.primary
                            opacity: cell.inMonth || cellArea.containsMouse ? 1 : 0.35
                            font.pixelSize: 11
                            font.bold: cell.isSelected
                        }

                        MouseArea {
                            id: cellArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                menu.selected = new Date(cell.d.getFullYear(), cell.d.getMonth(), cell.d.getDate());
                                if (!cell.inMonth) {
                                    menu.year = cell.d.getFullYear();
                                    menu.month = cell.d.getMonth();
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---- Selected day info (click to jump back to today) ----
        Pill {
            id: info
            Layout.topMargin: 3
            Layout.preferredHeight: 42
            hovered: infoArea.containsMouse

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 1

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDate(menu.selected, "dddd, d MMMM yyyy")
                    color: info.fg
                    font.pixelSize: 11
                    font.bold: true
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Week " + menu.isoWeek(menu.selected)
                          + "  \u00B7  Day " + menu.dayOfYear(menu.selected)
                          + "  \u00B7  " + menu.relative(menu.selected)
                    color: info.fg
                    opacity: 0.8
                    font.pixelSize: 10
                }
            }
            MouseArea {
                id: infoArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: menu.goToday()
            }
        }
    }

    // scroll anywhere: month, or year with Ctrl (doesn't swallow clicks)
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            const dir = wheel.angleDelta.y > 0 ? -1 : 1;
            if (wheel.modifiers & Qt.ControlModifier)
                menu.shiftYear(dir);
            else
                menu.shiftMonth(dir);
            wheel.accepted = true;
        }
    }
}