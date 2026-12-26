import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: control
    parent: Overlay.overlay
    modal: true
    focus: true
    dim: true
    x: parent ? (parent.width - width * zoom) / 2 : 0
    y: parent ? (parent.height - height * zoom) / 2 : 0
    width: Math.min(parent ? (parent.width - 24) / zoom : 340, 380)
    height: Math.min(implicitHeight, parent ? (parent.height - 48) / zoom : 460)
    padding: 18
    leftPadding: 18
    rightPadding: 18
    topPadding: 18
    bottomPadding: 18
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property real uiScale: 1.0
    readonly property real zoom: scheduleManager.uiScalePercent / 100
    scale: zoom
    transformOrigin: Popup.TopLeft

    property bool found: false
    property string teacherName: ""
    property string teacherEmail: ""
    property string teacherKafedra: ""
    property bool copiedFeedback: false

    signal requestOpenSchedule(string teacherName)

    function openForTeacher(rawName) {
        var clean = rawName ? rawName.trim() : ""
        if (clean === "") return
        var info = scheduleManager.getTeacherInfo(clean)
        control.found = Boolean(info && info.found)
        control.teacherName = (info && info.name) ? info.name : clean
        control.teacherEmail = (info && info.email) ? info.email : ""
        control.teacherKafedra = (info && info.kafedra) ? info.kafedra : ""
        control.copiedFeedback = false
        copiedTimer.stop()
        control.open()
    }

    Timer {
        id: copiedTimer
        interval: 1600
        onTriggered: control.copiedFeedback = false
    }

    background: Rectangle {
        color: Theme.surface
        radius: 16
        border.color: Theme.border
        border.width: 1.5
    }

    contentItem: ColumnLayout {
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: i18n.t("teacher_info_title")
                font.bold: true
                font.pixelSize: Math.round(16 * control.uiScale)
                color: Theme.textPrimary
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            Button {
                id: closeBtn
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                padding: 0
                leftPadding: 0
                rightPadding: 0
                topPadding: 0
                bottomPadding: 0
                horizontalPadding: 0
                verticalPadding: 0
                leftInset: 0
                rightInset: 0
                topInset: 0
                bottomInset: 0

                contentItem: Item {
                    Image {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        source: "../icons/close.svg"
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                    }
                }

                background: Rectangle {
                    color: closeBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                    radius: 16
                }

                onClicked: control.close()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.surfaceRaised
        }

        // Full Name
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: nameCol.implicitHeight + 20
            radius: 10
            color: Theme.inputColor
            border.color: Theme.border
            border.width: 1

            ColumnLayout {
                id: nameCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 4

                Text {
                    text: i18n.t("teacher_name_label")
                    font.pixelSize: Math.round(11 * control.uiScale)
                    color: Theme.textSecondary
                }

                Text {
                    text: control.teacherName
                    font.bold: true
                    font.pixelSize: Math.round(15 * control.uiScale)
                    color: Theme.textPrimary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        // Kafedra
        Rectangle {
            visible: control.found
            Layout.fillWidth: true
            implicitHeight: kafCol.implicitHeight + 20
            radius: 10
            color: Theme.inputColor
            border.color: Theme.border
            border.width: 1

            ColumnLayout {
                id: kafCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 4

                Text {
                    text: i18n.t("teacher_kafedra_label")
                    font.pixelSize: Math.round(11 * control.uiScale)
                    color: Theme.textSecondary
                }

                Text {
                    text: control.teacherKafedra !== "" ? control.teacherKafedra : i18n.t("not_specified")
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: control.teacherKafedra !== "" ? Theme.textPrimary : Theme.textTertiary
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        // Email
        Rectangle {
            visible: control.found
            Layout.fillWidth: true
            implicitHeight: emailCol.implicitHeight + 20
            radius: 10
            color: Theme.inputColor
            border.color: Theme.border
            border.width: 1

            ColumnLayout {
                id: emailCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Text {
                    text: i18n.t("teacher_email_label")
                    font.pixelSize: Math.round(11 * control.uiScale)
                    color: Theme.textSecondary
                }

                Text {
                    text: control.teacherEmail !== "" ? control.teacherEmail : i18n.t("not_specified")
                    font.bold: control.teacherEmail !== ""
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: control.teacherEmail !== "" ? Theme.accent : Theme.textTertiary
                    wrapMode: Text.WrapAnywhere
                    Layout.fillWidth: true
                }

                RowLayout {
                    visible: control.teacherEmail !== ""
                    Layout.fillWidth: true
                    spacing: 8

                    Button {
                        id: copyEmailBtn
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        padding: 0
                        leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0

                        contentItem: Text {
                            text: control.copiedFeedback ? i18n.t("copied") : i18n.t("copy")
                            font.bold: true
                            font.pixelSize: Math.round(12 * control.uiScale)
                            color: Theme.textPrimary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        background: Rectangle {
                            color: copyEmailBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                            radius: 8
                            border.color: Theme.border
                        }

                        onClicked: {
                            scheduleManager.copyToClipboard(control.teacherEmail)
                            control.copiedFeedback = true
                            copiedTimer.restart()
                        }
                    }

                    Button {
                        id: mailtoBtn
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        padding: 0
                        leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0

                        contentItem: Text {
                            text: i18n.t("write_email")
                            font.bold: true
                            font.pixelSize: Math.round(12 * control.uiScale)
                            color: Theme.onAccent
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        background: Rectangle {
                            color: mailtoBtn.pressed ? Theme.accentPressed : Theme.accent
                            radius: 8
                        }

                        onClicked: Qt.openUrlExternally("mailto:" + control.teacherEmail)
                    }
                }
            }
        }

        // Not found notice
        Rectangle {
            visible: !control.found
            Layout.fillWidth: true
            implicitHeight: notFoundText.implicitHeight + 20
            radius: 10
            color: Theme.inputColor
            border.color: Theme.border
            border.width: 1

            Text {
                id: notFoundText
                anchors.fill: parent
                anchors.margins: 10
                text: i18n.t("teacher_info_not_found")
                font.pixelSize: Math.round(12 * control.uiScale)
                color: Theme.textSecondary
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }
        }

        // Open teacher schedule button
        Button {
            id: openScheduleBtn
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            padding: 0
            leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0

            contentItem: Text {
                text: i18n.t("teacher_open_schedule")
                font.bold: true
                font.pixelSize: Math.round(13 * control.uiScale)
                color: Theme.onAccent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

            background: Rectangle {
                color: openScheduleBtn.pressed ? Theme.accentPressed : Theme.accent
                radius: 8
            }

            onClicked: {
                var target = control.teacherName
                control.close()
                control.requestOpenSchedule(target)
            }
        }
    }
}
