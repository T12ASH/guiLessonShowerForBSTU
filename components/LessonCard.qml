import QtQuick
import QtQuick.Layouts

Rectangle {
    id: card
    width: ListView.view ? ListView.view.width : (parent ? parent.width : 0)
    implicitHeight: layout.implicitHeight + (isCompact ? 20 : 24)
    height: implicitHeight

    property var lessonData: null
    property real uiScale: 1.0
    property bool isCompact: false
    property bool isViewingToday: false
    property date currentTime: new Date()
    property bool teacherClickable: false

    signal teacherClicked(string teacherName)

    function typeColor(rawType) {
        var light = Theme.isLight
        if (!rawType) return light ? "#2563eb" : "#93c5fd"
        var t = rawType.toLowerCase()
        if (t.indexOf("экзамен") !== -1) return light ? "#c2410c" : "#fb923c"
        if (t.indexOf("зачет") !== -1) return light ? "#15803d" : "#4ade80"
        if (t.indexOf("консультац") !== -1) return light ? "#1d4ed8" : "#60a5fa"
        return light ? "#2563eb" : "#93c5fd"
    }

    readonly property var statusInfo: {
        var timeStr = lessonData ? lessonData.time : ""
        if (!isViewingToday || !timeStr) {
            return { state: "normal", text: "", iconSource: "", badgeColor: "" }
        }

        var parts = timeStr.split("-")
        if (parts.length < 2) return { state: "normal", text: "", iconSource: "", badgeColor: "" }

        var startParts = parts[0].trim().split(":")
        var endParts = parts[1].trim().split(":")
        if (startParts.length < 2 || endParts.length < 2) return { state: "normal", text: "", iconSource: "", badgeColor: "" }

        var startSec = parseInt(startParts[0], 10) * 3600 + parseInt(startParts[1], 10) * 60
        var endSec = parseInt(endParts[0], 10) * 3600 + parseInt(endParts[1], 10) * 60

        var nowSec = currentTime.getHours() * 3600 +
                     currentTime.getMinutes() * 60 +
                     currentTime.getSeconds()

        if (nowSec >= startSec && nowSec < endSec) {
            var diffSec = endSec - nowSec
            var diffMin = Math.floor(diffSec / 60)
            var diffS = diffSec % 60
            var sStr = diffS < 10 ? "0" + diffS : diffS
            return {
                state: "current",
                text: i18n.t("lesson_in_progress") + diffMin + ":" + sStr,
                iconSource: "../icons/play_circle.svg",
                badgeColor: Theme.isLight ? "#15803d" : "#4ade80"
            }
        }

        if (nowSec < startSec && (startSec - nowSec) <= 15 * 60) {
            var untilSec = startSec - nowSec
            var untilMin = Math.floor(untilSec / 60)
            var untilS = untilSec % 60
            var uStr = untilS < 10 ? "0" + untilS : untilS
            return {
                state: "upcoming_soon",
                text: i18n.t("lesson_soon") + untilMin + ":" + uStr,
                iconSource: "../icons/hourglass.svg",
                badgeColor: Theme.isLight ? "#c2410c" : "#fb923c"
            }
        }

        if (nowSec >= endSec) {
            return {
                state: "past",
                text: i18n.t("lesson_finished"),
                iconSource: "",
                badgeColor: Theme.textSecondary
            }
        }

        return { state: "future", text: "", iconSource: "", badgeColor: "" }
    }

    opacity: statusInfo.state === "past" ? 0.5 : 1.0

    color: {
        if (statusInfo.state === "current") return Theme.cardCurrent
        if (statusInfo.state === "upcoming_soon") return Theme.cardSoon
        if (statusInfo.state === "past") return Theme.cardPast
        return Theme.surfaceAlt
    }
    radius: 10
    border.width: (statusInfo.state === "current" || statusInfo.state === "upcoming_soon") ? 2 : 1
    border.color: {
        if (statusInfo.state === "current") return "#22c55e"
        if (statusInfo.state === "upcoming_soon") return "#f59e0b"
        return Theme.border
    }

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: card.isCompact ? 10 : 12
        spacing: 6

        Rectangle {
            visible: card.statusInfo.text !== "" && card.statusInfo.state !== "past"
            Layout.fillWidth: true
            Layout.preferredHeight: 22
            radius: 4
            color: card.statusInfo.state === "current" ? (Theme.isLight ? "#bbf7d0" : "#14532d") : (Theme.isLight ? "#fed7aa" : "#7c2d12")

            RowLayout {
                anchors.centerIn: parent
                spacing: 5

                Image {
                    visible: card.statusInfo.iconSource !== ""
                    Layout.preferredWidth: 12
                    Layout.preferredHeight: 12
                    source: card.statusInfo.iconSource
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: card.statusInfo.text
                    font.bold: true
                    font.pixelSize: Math.round(11 * card.uiScale)
                    color: card.statusInfo.badgeColor
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: card.lessonData ? card.lessonData.time : ""
                font.bold: true
                font.pixelSize: Math.round(13 * card.uiScale)
                color: Theme.textPrimary
                verticalAlignment: Text.AlignVCenter
            }

            Rectangle {
                property string wType: card.lessonData ? card.lessonData.weekType : "all"
                property string rawType: card.lessonData ? card.lessonData.type : ""
                property bool isSessionEvent: {
                    var t = rawType.toLowerCase()
                    return t.indexOf("экзамен") !== -1 || t.indexOf("зачет") !== -1 || t.indexOf("консультац") !== -1
                }
                visible: !isSessionEvent
                color: wType === "all" ? Theme.surfaceRaised : (Theme.isLight ? "#dbeafe" : "#1e3a5f")
                radius: 4
                Layout.preferredHeight: 20
                Layout.preferredWidth: weekTypeLabel.contentWidth + 12

                Text {
                    id: weekTypeLabel
                    anchors.fill: parent
                    text: parent.wType === "all" ? i18n.t("all_weeks") : parent.wType
                    color: parent.wType === "all" ? Theme.textSecondary : (Theme.isLight ? "#1d4ed8" : "#60a5fa")
                    font.pixelSize: Math.round(10 * card.uiScale)
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Text {
                property string rawType: card.lessonData ? card.lessonData.type : ""
                text: i18n.translateType(rawType)
                font.pixelSize: Math.round(11 * card.uiScale)
                font.bold: true
                color: card.typeColor(rawType)
                visible: rawType !== ""
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
        }

        Text {
            text: card.lessonData ? card.lessonData.name : ""
            font.bold: true
            font.pixelSize: Math.round(14 * card.uiScale)
            color: Theme.textPrimary
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            Layout.preferredWidth: 0
            Layout.minimumWidth: 0
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                id: teacherSlot
                property string teacherName: card.lessonData ? card.lessonData.teacher : ""
                visible: teacherName !== ""
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                Layout.preferredHeight: teacherChip.height

                TextMetrics {
                    id: teacherMetrics
                    font: teacherText.font
                    text: teacherSlot.teacherName
                }

                Rectangle {
                    id: teacherChip
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: card.teacherClickable
                           ? Math.min(parent.width, Math.ceil(teacherMetrics.width) + 36)
                           : parent.width
                    height: card.teacherClickable
                            ? Math.max(28, teacherText.implicitHeight + 10)
                            : Math.max(22, teacherText.implicitHeight)
                    radius: 7
                    color: {
                        if (!card.teacherClickable) return "transparent"
                        if (teacherMouseArea.pressed) return Theme.accentPressed
                        if (teacherMouseArea.containsMouse) return Theme.accentBorder
                        return Theme.accentSoft
                    }
                    border.width: card.teacherClickable ? 1 : 0
                    border.color: Theme.accentBorder

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: card.teacherClickable ? 9 : 0
                        anchors.rightMargin: card.teacherClickable ? 7 : 0
                        spacing: 4

                        Text {
                            id: teacherText
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.minimumWidth: 0
                            text: teacherSlot.teacherName
                            font.pixelSize: Math.round(12 * card.uiScale)
                            font.weight: card.teacherClickable ? Font.Medium : Font.Normal
                            color: card.teacherClickable
                                   ? (teacherMouseArea.pressed ? Theme.onAccent : Theme.textPrimary)
                                   : Theme.textBody
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Image {
                            visible: card.teacherClickable
                            Layout.preferredWidth: 10
                            Layout.preferredHeight: 10
                            Layout.alignment: Qt.AlignVCenter
                            source: "../icons/chevron_right.svg"
                            fillMode: Image.PreserveAspectFit
                            mipmap: true
                            opacity: 0.75
                        }
                    }

                    MouseArea {
                        id: teacherMouseArea
                        anchors.fill: parent
                        hoverEnabled: card.teacherClickable
                        enabled: card.teacherClickable && teacherSlot.teacherName !== ""
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: card.teacherClicked(teacherSlot.teacherName)
                    }
                }
            }

            Text {
                property string roomName: card.lessonData ? card.lessonData.classRoom : ""
                text: i18n.formatRoom(roomName)
                font.pixelSize: Math.round(12 * card.uiScale)
                font.bold: true
                color: Theme.isLight ? "#b45309" : "#fde047"
                visible: roomName !== ""
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
