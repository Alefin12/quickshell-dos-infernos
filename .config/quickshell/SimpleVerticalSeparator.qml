import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import QtQuick.Effects
import Quickshell.Widgets


Rectangle{
    property var radiusNumber: null
    width: 2
    height: 5
    radius: radiusNumber
    color:  Qt.darker(Colors.md3.on_primary, 0.3)
}