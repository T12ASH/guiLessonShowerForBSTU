import QtQuick
import QtQuick.Controls

// Slider with a custom two-colour track, used by the appearance settings.
Slider {
    id: control

    property color trackFrom: "#000000"
    property color trackTo: "#ffffff"

    padding: 0
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    implicitHeight: 26

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: 8
        radius: 4
        border.color: Theme.border
        border.width: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: control.trackFrom }
            GradientStop { position: 1.0; color: control.trackTo }
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: 18
        height: 18
        radius: 9
        color: Theme.textPrimary
        border.color: Qt.rgba(0, 0, 0, 0.45)
        border.width: 1
    }
}
