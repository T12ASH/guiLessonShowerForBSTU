import QtQuick

// Full-window backdrop: either a built-in gradient preset or the picture the
// user imported, followed by a dimming layer that keeps the schedule readable.
Item {
    id: bg
    anchors.fill: parent
    z: -1
    clip: true

    readonly property var stops: Theme.gradientColors(Theme.backgroundId)
    readonly property bool isGradient: Theme.backgroundId !== "none" && Theme.backgroundId !== "image"

    Rectangle {
        anchors.fill: parent
        visible: bg.isGradient
        opacity: Theme.backgroundOpacity
        gradient: Gradient {
            GradientStop { position: 0.0; color: bg.stops.length > 0 ? bg.stops[0] : Theme.windowColor }
            GradientStop { position: 0.55; color: bg.stops.length > 1 ? bg.stops[1] : Theme.windowColor }
            GradientStop { position: 1.0; color: bg.stops.length > 2 ? bg.stops[2] : Theme.windowColor }
        }
    }

    Image {
        anchors.fill: parent
        clip: true
        smooth: true
        visible: Theme.backgroundId === "image" && status === Image.Ready
        source: Theme.backgroundId === "image" ? Theme.backgroundImage : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        opacity: Theme.backgroundOpacity
    }

    Rectangle {
        anchors.fill: parent
        visible: Theme.hasBackground
        color: Qt.rgba(0.07, 0.07, 0.08, Theme.backgroundDim)
    }
}