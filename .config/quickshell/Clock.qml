import QtQuick
import QtQuick.Layouts
import Quickshell
import QtQuick.Effects

Item{
id:root

property var radiusNumber: null
Layout.preferredWidth: myRectangle.width
Layout.preferredHeight: myRectangle.height
RectangularShadow {
    anchors.fill: myRectangle
    offset.x: 0
    offset.y: 1
    radius: myRectangle.radius
    blur: 3
    spread: 2
    color: Qt.darker(Colors.md3.primary, 1.5)
}
Rectangle {
    id: myRectangle
    implicitWidth: 60
    implicitHeight: 20
    color:  Qt.darker(Colors.md3.on_primary,0.5)
    border.color: Colors.md3.primary_fixed_dim
    border.width: 0
    radius: radiusNumber

    RowLayout {
        anchors.fill: parent

        Text {
            Layout.alignment: Qt.AlignCenter
            text: Qt.formatDateTime(clock.date, "hh:mm")
            color: Colors.md3.primary
                font {
            pixelSize: 12
        }

            SystemClock {
                id: clock

                precision: SystemClock.Minutes
            }

        }

    }

}

MouseArea {
    anchors.fill: myRectangle
    cursorShape: Qt.PointingHandCursor
    onClicked: island.togglePopup("calendar", undefined, myRectangle)
}
}