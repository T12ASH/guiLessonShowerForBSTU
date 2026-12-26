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
    height: Math.min(implicitHeight, parent ? (parent.height - 48) / zoom : 500)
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

    readonly property bool isAlert: scheduleManager.remoteNoticeMode === "alert"

    function formatNoticeHtml(raw) {
        if (!raw) return ""
        var escaped = raw
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
        var linkColor = Theme.isLight ? "#2563eb" : "#60a5fa"
        var linked = escaped.replace(/(https?:\/\/[^\s<]+)/g,
            "<a href=\"$1\" style=\"color:" + linkColor + ";\">$1</a>")
        return linked.replace(/\n/g, "<br>")
    }

    background: Rectangle {
        color: Theme.surface
        radius: 16
        border.color: control.isAlert ? "#FF8A00" : Theme.border
        border.width: control.isAlert ? 1.8 : 1.5
    }

    contentItem: ColumnLayout {
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Image {
                Layout.preferredWidth: Math.round(24 * control.uiScale)
                Layout.preferredHeight: Math.round(24 * control.uiScale)
                source: control.isAlert ? "../icons/alert.svg" : "../icons/info.svg"
                fillMode: Image.PreserveAspectFit
                mipmap: true
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: control.isAlert ? i18n.t("notice_alert_title") : i18n.t("notice_info_title")
                font.bold: true
                font.pixelSize: Math.round(16 * control.uiScale)
                color: control.isAlert ? "#FF8A00" : Theme.textPrimary
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }

            Button {
                id: closeNoticeBtn
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                padding: 0
                leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0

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
                    color: closeNoticeBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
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

        Flickable {
            id: noticeFlick
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(noticeBodyBox.height, 280)
            clip: true
            contentWidth: width
            contentHeight: noticeBodyBox.height
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            Rectangle {
                id: noticeBodyBox
                width: noticeFlick.width
                height: noticeBodyText.implicitHeight + 24
                radius: 10
                color: Theme.inputColor
                border.color: Theme.border
                border.width: 1
                clip: true

                Text {
                    id: noticeBodyText
                    x: 12
                    y: 12
                    width: Math.max(0, noticeBodyBox.width - 24)
                    text: control.formatNoticeHtml(scheduleManager.remoteNoticeText)
                    textFormat: Text.RichText
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: Theme.textPrimary
                    wrapMode: Text.Wrap
                    onLinkActivated: function(link) {
                        Qt.openUrlExternally(link)
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                id: okNoticeBtn
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                padding: 0
                leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0

                contentItem: Text {
                    text: i18n.t("notice_ok")
                    font.bold: true
                    font.pixelSize: Math.round(14 * control.uiScale)
                    color: Theme.onAccent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    color: control.isAlert
                           ? (okNoticeBtn.pressed ? "#d97706" : "#FF8A00")
                           : (okNoticeBtn.pressed ? Theme.accentPressed : Theme.accent)
                    radius: 8
                }

                onClicked: control.close()
            }

            Button {
                id: muteNoticeBtn
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                padding: 0
                leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0

                contentItem: Text {
                    text: i18n.t("notice_dont_show_again")
                    font.pixelSize: Math.round(12 * control.uiScale)
                    color: Theme.textSecondary
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }

                background: Rectangle {
                    color: muteNoticeBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                    radius: 8
                    border.color: Theme.border
                    border.width: 1
                }

                onClicked: {
                    scheduleManager.dismissRemoteNotice()
                    control.close()
                }
            }
        }
    }
}
