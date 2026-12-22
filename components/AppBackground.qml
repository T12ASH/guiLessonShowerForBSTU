import QtQuick

// Full-window backdrop: optional user-selected background image, followed by
// a dimming layer that keeps the schedule readable.
Item {
    id: bg
    anchors.fill: parent
    z: -1
    clip: true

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
        color: Theme.isLight ? Qt.rgba(0.96, 0.96, 0.97, Theme.backgroundDim) : Qt.rgba(0.07, 0.07, 0.08, Theme.backgroundDim)
    }
}