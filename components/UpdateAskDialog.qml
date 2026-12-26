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
    width: Math.min(parent ? (parent.width - 24) / zoom : 360, 390)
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
    property var updater: null
    readonly property var activeUpdater: updater ? updater : (typeof appUpdater !== "undefined" ? appUpdater : null)

    onClosed: {
        // If the user dismisses the dialog without explicitly choosing anything,
        // treat it as a decline so we do not keep waiting forever.
        if (activeUpdater && activeUpdater.awaitingDownloadConsent) {
            activeUpdater.declineDownload()
        }
    }

    background: Rectangle {
        color: Theme.surface
        radius: 16
        border.color: Theme.border
        border.width: 1.5
    }

    contentItem: ColumnLayout {
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Image {
                Layout.preferredWidth: Math.round(22 * control.uiScale)
                Layout.preferredHeight: Math.round(22 * control.uiScale)
                source: "../icons/updater.svg"
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }

            Text {
                text: i18n.t("update_ask_title")
                font.bold: true
                font.pixelSize: Math.round(16 * control.uiScale)
                color: Theme.textPrimary
                Layout.fillWidth: true
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            Button {
                id: askCloseBtn
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                padding: 0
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
                    color: askCloseBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                    radius: 16
                }
                onClicked: {
                    if (control.activeUpdater && control.activeUpdater.awaitingDownloadConsent) {
                        control.activeUpdater.declineDownload()
                    }
                    control.close()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.surfaceRaised
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(38 * control.uiScale)
            radius: 8
            color: Theme.inputColor
            border.color: Theme.border
            border.width: 1

            RowLayout {
                anchors.centerIn: parent
                spacing: 8

                Text {
                    text: control.activeUpdater ? control.activeUpdater.currentVersion : ""
                    font.bold: true
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: Theme.textSecondary
                }

                Text {
                    text: "→"
                    font.bold: true
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: Theme.accent
                }

                Text {
                    text: control.activeUpdater ? control.activeUpdater.newVersion : ""
                    font.bold: true
                    font.pixelSize: Math.round(14 * control.uiScale)
                    color: "#34d399"
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: i18n.t("update_ask_desc")
            font.pixelSize: Math.round(12 * control.uiScale)
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
        }

        Rectangle {
            visible: control.activeUpdater && control.activeUpdater.changelog !== ""
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(130, changelogText.implicitHeight + 16)
            radius: 8
            color: Theme.inputColor
            border.color: Theme.surfaceRaised
            border.width: 1
            clip: true

            Flickable {
                anchors.fill: parent
                anchors.margins: 8
                contentWidth: width
                contentHeight: changelogText.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                Text {
                    id: changelogText
                    width: parent.width - 10
                    text: control.activeUpdater ? control.activeUpdater.changelog : ""
                    font.pixelSize: Math.round(11 * control.uiScale)
                    color: Theme.textBody
                    wrapMode: Text.WordWrap
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8

            Button {
                id: declineBtn
                Layout.preferredWidth: Math.round(110 * control.uiScale)
                Layout.preferredHeight: 40
                padding: 0
                contentItem: Item {
                    Text {
                        elide: Text.ElideRight
                        anchors.fill: parent
                        text: i18n.t("decline")
                        font.pixelSize: Math.round(13 * control.uiScale)
                        color: Theme.textSecondary
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
                background: Rectangle {
                    color: declineBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                    radius: 8
                }
                onClicked: {
                    if (control.activeUpdater && control.activeUpdater.awaitingDownloadConsent) {
                        control.activeUpdater.declineDownload()
                    }
                    control.close()
                }
            }

            Button {
                id: downloadBtn
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                padding: 0
                contentItem: Item {
                    Text {
                        elide: Text.ElideRight
                        anchors.fill: parent
                        text: i18n.t("download")
                        font.bold: true
                        font.pixelSize: Math.round(13 * control.uiScale)
                        color: Theme.onAccent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
                background: Rectangle {
                    color: downloadBtn.pressed ? Theme.accentPressed : Theme.accent
                    radius: 8
                }
                onClicked: {
                    if (control.activeUpdater && control.activeUpdater.awaitingDownloadConsent) {
                        control.activeUpdater.agreeToDownload()
                    }
                    control.close()
                }
            }
        }

        Button {
            id: skipVersionBtn
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            padding: 0
            leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0

            contentItem: Text {
                text: i18n.t("skip_update")
                font.pixelSize: Math.round(12 * control.uiScale)
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

            background: Rectangle {
                color: skipVersionBtn.pressed ? Theme.borderStrong : "transparent"
                radius: 8
                border.color: Theme.border
                border.width: 1
            }

            onClicked: {
                if (control.activeUpdater) {
                    control.activeUpdater.skipUpdate()
                }
                control.close()
            }
        }
    }
}