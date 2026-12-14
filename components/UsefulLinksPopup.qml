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
    width: Math.min(parent ? (parent.width - 24) / zoom : 360, 380)
    height: Math.min(parent ? (parent.height - 48) / zoom : 520, 520)
    padding: 16
    leftPadding: 16
    rightPadding: 16
    topPadding: 16
    bottomPadding: 16
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property real uiScale: 1.0
    readonly property real zoom: scheduleManager.uiScalePercent / 100
    scale: zoom
    transformOrigin: Popup.TopLeft

    onOpened: {
        scheduleManager.fetchUsefulLinks()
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

            Text {
                text: i18n.t("useful_links")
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
                id: closeUsefulLinksBtn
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
                    color: closeUsefulLinksBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                    radius: 16
                }

                onClicked: control.close()
            }
        }

        ColumnLayout {
            visible: scheduleManager.isLoadingUsefulLinks && scheduleManager.usefulLinks.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            Item { Layout.fillHeight: true }

            BusyIndicator {
                Layout.alignment: Qt.AlignHCenter
                running: true
            }

            Text {
                Layout.fillWidth: true
                text: i18n.t("loading")
                font.pixelSize: Math.round(13 * control.uiScale)
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
            }

            Item { Layout.fillHeight: true }
        }

        ColumnLayout {
            visible: !scheduleManager.isLoadingUsefulLinks
                     && scheduleManager.hasUsefulLinksError
                     && scheduleManager.usefulLinks.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            Item { Layout.fillHeight: true }

            Text {
                Layout.fillWidth: true
                text: i18n.t("useful_links_error")
                font.pixelSize: Math.round(13 * control.uiScale)
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Button {
                id: retryUsefulLinksBtn
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 140
                Layout.preferredHeight: 38
                padding: 0

                contentItem: Text {
                    text: i18n.t("retry")
                    color: Theme.onAccent
                    font.bold: true
                    font.pixelSize: Math.round(13 * control.uiScale)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    color: retryUsefulLinksBtn.pressed ? Theme.accentPressed : Theme.accent
                    radius: 8
                }

                onClicked: scheduleManager.fetchUsefulLinks()
            }

            Item { Layout.fillHeight: true }
        }

        Text {
            visible: !scheduleManager.isLoadingUsefulLinks
                     && !scheduleManager.hasUsefulLinksError
                     && scheduleManager.usefulLinks.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: i18n.t("useful_links_empty")
            font.pixelSize: Math.round(13 * control.uiScale)
            color: Theme.textSecondary
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        ListView {
            id: usefulLinksListView
            visible: scheduleManager.usefulLinks.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: scheduleManager.usefulLinks

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            delegate: Button {
                id: usefulLinkItemBtn
                width: usefulLinksListView.width
                height: 44
                hoverEnabled: true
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
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            text: modelData.title
                            color: Theme.textPrimary
                            font.bold: true
                            font.pixelSize: Math.round(13 * control.uiScale)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Image {
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            source: "../icons/chevron_right.svg"
                            fillMode: Image.PreserveAspectFit
                            mipmap: true
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }
                }

                background: Rectangle {
                    color: usefulLinkItemBtn.pressed
                           ? Theme.surfaceRaised
                           : (usefulLinkItemBtn.hovered ? Theme.hoverSurface : Theme.inputColor)
                    radius: 8
                    border.color: usefulLinkItemBtn.pressed
                                  ? Theme.accent
                                  : (usefulLinkItemBtn.hovered ? Theme.borderStrong : Theme.border)
                    border.width: 1.5
                }

                onClicked: Qt.openUrlExternally(modelData.url)
            }
        }
    }
}
