import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: shellRoot

    signal launcherToggle()

    // SUPER tap -> toggles the launcher on the focused monitor
    GlobalShortcut {
        appid: "quickshell"
        name: "launcher"
        description: "Toggle app launcher"
        onPressed: shellRoot.launcherToggle()
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: root
            mask: Region { item: { root, island } }
            required property var modelData
            screen: modelData
            width: 500
            implicitHeight: 1000          // room for the island to grow; mask keeps input limited to the island
            color: "transparent"
            exclusiveZone: 43
            anchors {
                top: true
                left: true
                right: true
            }

            margins {
                top: 0
            }

            // keyboard input only while the launcher is open
            WlrLayershell.keyboardFocus: island.activePopup === "launcher"
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None

            Connections {
                target: shellRoot
                function onLauncherToggle() {
                    const fm = Hyprland.focusedMonitor;
                    if (!fm || fm.name === root.modelData.name)
                        island.togglePopup("launcher");
                }
            }

            // click anywhere outside the island closes the merged popup
            // click anywhere outside the island closes the merged popup
            // (disabled for the launcher: it holds exclusive keyboard focus and closes on Esc / SUPER)
            HyprlandFocusGrab {
                windows: [root]
                active: island.menuOpen && island.activePopup !== "launcher"
                onCleared: island.closeMenu()
            }

            CenterIsland {
                id: island; mainRadiusNumber:4; cornerRadius: 8; topRadius: 6; bottomRadius: 6; flareRadius: 6
            }
        }
    }
}