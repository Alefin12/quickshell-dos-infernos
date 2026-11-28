import QtQuick
import QtQml
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

// Tray context menu rendered inside the island. Submenus drill in with a Back row.
Item {
    id: menu
    property var radiusNumber: null
    property var trayItem: null
    property var menuStack: []          // opened submenu entries, last = current
    readonly property bool inSubmenu: menuStack.length > 0
    property var currentModel: rootOpener.children
    signal closeRequested()

    readonly property int entryHeight: 28 

    implicitWidth: 200 
    implicitHeight: column.implicitHeight 
    onTrayItemChanged: menuStack = []

    function pushSubmenu(entry) {
        // deferred so the clicked delegate isn't destroyed inside its own handler
        Qt.callLater(() => { menu.menuStack = menu.menuStack.concat([entry]); });
    }
    function popSubmenu() {
        Qt.callLater(() => { menu.menuStack = menu.menuStack.slice(0, -1); });
    }
    function updateModel() {
        const n = subOpeners.count;
        const o = n > 0 ? subOpeners.objectAt(n - 1) : null;
        menu.currentModel = o ? o.children : rootOpener.children;
    }

    // Root opener stays alive the whole time, so root entries stay valid
    QsMenuOpener {
        id: rootOpener
        menu: menu.trayItem ? menu.trayItem.menu : null
    }

    // One opener per stack level, alive while that level is on the stack
    Instantiator {
        id: subOpeners
        model: menu.menuStack
        delegate: QsMenuOpener {
            required property var modelData
            menu: modelData
        }
        onObjectAdded: Qt.callLater(menu.updateModel)
        onObjectRemoved: Qt.callLater(menu.updateModel)
    }

    ColumnLayout {
        id: column
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 5
        spacing: 3

        // Back row (only inside a submenu)
        Rectangle {
            visible: menu.inSubmenu
            Layout.fillWidth: true
            Layout.preferredHeight: visible ? menu.entryHeight : 0
            radius: menu.radiusNumber
            color: backArea.containsMouse ? Colors.md3.primary : Qt.darker(Colors.md3.on_primary, 0.5)
            border.width: 3
            border.color: backArea.containsMouse ? Qt.darker(Colors.md3.on_primary, 0.5) : Colors.md3.primary
            Layout.leftMargin: 5
            Layout.rightMargin: 5

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 8
                text: "\u2039  Back"
                font.pixelSize: 12
                color: backArea.containsMouse ? Qt.darker(Colors.md3.on_primary, 0.5) : Colors.md3.primary
            }
            MouseArea {
                id: backArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: menu.popSubmenu()
            }
        }

        Repeater {
            model: menu.currentModel
            
            delegate: Item {
                id: entryDelegate

                required property QsMenuEntry modelData

                Layout.fillWidth: true
                implicitHeight: modelData.isSeparator ? 9 : menu.entryHeight

                Rectangle {
                    visible: entryDelegate.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 80
                    anchors.rightMargin: 80
                    anchors.topMargin: 0
                    anchors.bottomMargin: 0
                    height:3
                    color: Qt.darker(Colors.md3.on_primary, 0.5)
                }

                Rectangle {
                    visible: !entryDelegate.modelData.isSeparator
                    anchors.fill: parent
                    radius: menu.radiusNumber
                    color: entryMouseArea.containsMouse ? Colors.md3.primary : Qt.darker(Colors.md3.on_primary, 0.5)
                    anchors.leftMargin: 5
                    anchors.rightMargin: 5
                    border {
                        width: 3
                        color: entryMouseArea.containsMouse ? Qt.darker(Colors.md3.on_primary, 0.5) : Colors.md3.primary
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 0

                        Text {
                            visible: entryDelegate.modelData.checkable
                            text: entryDelegate.modelData.checked ? "✓" : ""
                            color: entryMouseArea.containsMouse ? Qt.darker(Colors.md3.on_primary, 0.5) : Colors.md3.primary
                            font.pixelSize: 12
                            Layout.preferredWidth: 12
                        }

                        Text {
                            Layout.fillWidth: true
                            text: entryDelegate.modelData.text
                            color: entryMouseArea.containsMouse ? Qt.darker(Colors.md3.on_primary, 0.5) : Colors.md3.primary
                            font.pixelSize: 12
                            opacity: entryDelegate.modelData.enabled ? 1 : 0.4
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: entryDelegate.modelData.hasChildren
                            text: "\u203A"
                            color: entryMouseArea.containsMouse ? Qt.darker(Colors.md3.on_primary, 0.5) : Colors.md3.primary
                            font.pixelSize: 12
                        }
                    }

                    MouseArea {
                        id: entryMouseArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: entryDelegate.modelData.enabled
                        onClicked: {
                            const entry = entryDelegate.modelData;
                            if (entry.hasChildren) {
                                menu.pushSubmenu(entry);
                            } else {
                                entry.triggered();
                                menu.closeRequested();
                            }
                        }
                    }
                }
            }
        }
    }
}