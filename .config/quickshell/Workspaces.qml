import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import QtQuick.Effects
Item{
    id: workspace
    Layout.preferredWidth: !work2.isFocusedMonitor ? work2.width * 0.60 : work2.width
    property var radiusNumber: null
    Layout.preferredHeight: work2.height
    transform: Scale{
        origin.x: workspace.width / 6 
        origin.y: work2.height / 2
        xScale: !work2.isFocusedMonitor ? 0.60 : 1
        yScale: !work2.isFocusedMonitor ? 0.60 : 1
    }
RectangularShadow {
    anchors.fill: work2
    offset.x: 0
    offset.y: 1
    radius: work2.radius
    blur: 3
    spread: 1
    color:!work2.isFocusedMonitor ? "transparent " : Qt.darker(Colors.md3.primary, 1.5)
}
Rectangle {
    id: work2
    // NOTE: requires `follow_mouse` enabled in your Hyprland config for
    // Hyprland.focusedMonitor to update in real time as the cursor moves
    // between monitors (rather than only on window focus changes).
    readonly property bool isFocusedMonitor: Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === "DP-2"

    readonly property int targetContentWidth: {
        let w = 0;
        for (let i = 0; i < Hyprland.workspaces.values.length; i++) {
            const ws = Hyprland.workspaces.values[i];
            if (ws.monitor.name !== "DP-2" || ws.name === "special:magic")
                continue;
 // match your state widths
            w += ws.focused ? 35 : 19;
        }
        return w;
    }

    implicitWidth: !work2.isFocusedMonitor ? workspaces_area.width : workspaces_area.width + 16
    implicitHeight: 20
    radius: radiusNumber
    color: !work2.isFocusedMonitor ? "transparent" : Colors.md3.primary

    Behavior on color {
        ColorAnimation {
            duration: 0
        }
    }

    RowLayout {
        id: workspaces_area

        anchors.centerIn: parent
        spacing: -6

        Repeater {
            model: Hyprland.workspaces

            Shape {
                id: workspaces

                required property var modelData
                property bool hovered
                Layout.preferredHeight:  7
                visible: modelData.monitor.name === "DP-2" && modelData.name !== "special:magic"
                state: modelData.focused ? "focused" : (modelData.activeWorkspace ? "" : ((workspaces.hovered ? "hovered" : "active")))
                antialiasing: true
                smooth: true
                states: [
                    State {
                        name: "focused"

                        PropertyChanges {
                            target: workspaces
                            Layout.preferredWidth: 35
                        }

                    },
                    State {
                        name: "active"

                        PropertyChanges {
                            target: workspaces
                            Layout.preferredWidth: 17
                        }

                    },
                    State {
                        name: "hovered"

                        PropertyChanges {
                            target: workspaces
                            Layout.preferredWidth: 26
                        }

                    }
                ]
                transitions: [
                    Transition {
                        NumberAnimation {
                            properties: "Layout.preferredWidth"
                            duration: 400
                            easing.type: Easing.OutBack
                        }

                    }
                ]

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: workspaces.hovered = true
                    onExited: workspaces.hovered = false
                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + (modelData.id) + "})")
                }

                ShapePath {
                    fillColor: modelData.focused ? Qt.darker(Colors.md3.on_primary, 0.4) : Qt.darker(Colors.md3.on_primary, .3)
                    strokeColor: Colors.md3.primary_fixed_dim
                    strokeWidth: 0
                    startX: 8 
                    startY: 0

                    PathLine {
                        x: 15 + workspaces.width - 17
                        y: 0
                    }

                    PathLine {
                        x: 7 + workspaces.width - 17 
                        y: 8
                    }

                    PathLine {
                        x:  0
                        y:  8
                    }

                    PathLine {
                        x: 8
                        y: 0 
                    }

                }

                Behavior on Layout.minimumWidth {
                    NumberAnimation {
                        duration: 200
                    }

                }

            }

        }

    }

    Behavior on Layout.preferredWidth {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCirc
        }

    }

}
}