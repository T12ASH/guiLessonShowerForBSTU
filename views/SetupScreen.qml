import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: control
    anchors.fill: parent
    color: "transparent"

    property real uiScale: 1.0
    property string defaultGroup: "О-25-ИСТ-ииап-Б"
    property string selectedGroupDraft: ""
    property string selectedPeriodDraft: ""

    signal requestGroupPicker()
    signal requestPeriodPicker()
    signal requestRetry()
    signal requestDownload(string group, string period)

    Flickable {
        id: flickable
        anchors.fill: parent
        contentWidth: width
        contentHeight: Math.max(height, mainContentItem.implicitHeight + 40)
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Item {
            id: mainContentItem
            width: flickable.width
            implicitHeight: mainCol.implicitHeight
            height: Math.max(flickable.height, mainCol.implicitHeight + 40)

            ColumnLayout {
                id: mainCol
                anchors.centerIn: parent
                width: Math.min(parent.width - 28, 360)
                spacing: 14

        Rectangle {
            Layout.preferredWidth: Math.round(68 * control.uiScale)
            Layout.preferredHeight: Math.round(68 * control.uiScale)
            radius: 16
            color: Theme.surfaceAlt
            border.color: Theme.border
            Layout.alignment: Qt.AlignHCenter
            clip: true

            Image {
                anchors.fill: parent
                anchors.margins: 8
                source: "../icons/app.svg"
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                text: i18n.t("title")
                font.bold: true
                font.pixelSize: Math.round(20 * control.uiScale)
                color: Theme.textPrimary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                text: i18n.t("first_launch_prompt")
                font.pixelSize: Math.round(13 * control.uiScale)
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.surfaceRaised
            Layout.topMargin: 4
            Layout.bottomMargin: 4
        }

        ColumnLayout {
            visible: scheduleManager.isLoadingMeta && scheduleManager.availableGroups.length === 0
            Layout.fillWidth: true
            spacing: 12

            BusyIndicator {
                Layout.alignment: Qt.AlignHCenter
                running: true
            }

            Text {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                text: i18n.t("loading_groups")
                font.pixelSize: Math.round(13 * control.uiScale)
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        ColumnLayout {
            visible: !scheduleManager.isLoadingMeta && scheduleManager.availableGroups.length === 0
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredWidth: Math.round(44 * control.uiScale)
                Layout.preferredHeight: Math.round(44 * control.uiScale)
                radius: 22
                color: Theme.surfaceRaised
                Layout.alignment: Qt.AlignHCenter

                Image {
                    anchors.centerIn: parent
                    width: Math.round(18 * control.uiScale)
                    height: Math.round(18 * control.uiScale)
                    source: "../icons/close.svg"
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                text: i18n.t("network_error_title")
                font.bold: true
                font.pixelSize: Math.round(15 * control.uiScale)
                color: "#f87171"
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                text: i18n.t("network_error_desc")
                font.pixelSize: Math.round(12 * control.uiScale)
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Button {
                id: initialRetryBtn
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                Layout.topMargin: 4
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
                    Text {
                        elide: Text.ElideRight
                        anchors.fill: parent
                        text: i18n.t("retry")
                        font.bold: true
                        font.pixelSize: Math.round(14 * control.uiScale)
                        color: Theme.onAccent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                background: Rectangle {
                    color: initialRetryBtn.pressed ? Theme.accentPressed : Theme.accent
                    radius: 8
                }

                onClicked: control.requestRetry()
            }
        }

        ColumnLayout {
            visible: scheduleManager.availableGroups.length > 0
            Layout.fillWidth: true
            spacing: 14

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 0
                    Layout.minimumWidth: 0
                    text: i18n.t("group")
                    font.bold: true
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                }

                Button {
                    id: initialGroupSelectorBtn
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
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
                                text: control.selectedGroupDraft !== "" ? control.selectedGroupDraft : control.defaultGroup
                                color: Theme.textPrimary
                                font.pixelSize: Math.round(14 * control.uiScale)
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                Layout.minimumWidth: 0
                                elide: Text.ElideRight
                                verticalAlignment: Text.AlignVCenter
                            }

                            Image {
                                Layout.preferredWidth: 14
                                Layout.preferredHeight: 14
                                source: "../icons/arrow_down.svg"
                                fillMode: Image.PreserveAspectFit
                                mipmap: true
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }

                    background: Rectangle {
                        color: Theme.surfaceAlt
                        radius: 8
                        border.color: initialGroupSelectorBtn.pressed ? Theme.accent : Theme.border
                        border.width: 1.5
                    }

                    onClicked: control.requestGroupPicker()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 0
                    Layout.minimumWidth: 0
                    text: i18n.t("period")
                    font.bold: true
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                }

                Button {
                    id: initialPeriodSelectorBtn
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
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
                                text: control.selectedPeriodDraft !== ""
                                      ? scheduleManager.periodLabel(control.selectedPeriodDraft)
                                      : i18n.t("period_placeholder")
                                color: control.selectedPeriodDraft !== "" ? Theme.textPrimary : Theme.textTertiary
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
                                source: "../icons/arrow_down.svg"
                                fillMode: Image.PreserveAspectFit
                                mipmap: true
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }

                    background: Rectangle {
                        color: Theme.surfaceAlt
                        radius: 8
                        border.color: initialPeriodSelectorBtn.pressed ? Theme.accent : Theme.border
                        border.width: 1.5
                    }

                    onClicked: control.requestPeriodPicker()
                }
            }

            Button {
                id: startBtn
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                Layout.topMargin: 6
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
                enabled: !scheduleManager.isRefreshing

                contentItem: Item {
                    Text {
                        elide: Text.ElideRight
                        anchors.fill: parent
                        text: scheduleManager.isRefreshing ? i18n.t("loading") : i18n.t("download_schedule")
                        font.bold: true
                        font.pixelSize: Math.round(15 * control.uiScale)
                        color: Theme.onAccent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                background: Rectangle {
                    color: startBtn.pressed ? Theme.accentPressed : Theme.accent
                    radius: 10
                }

                onClicked: {
                    var grp = control.selectedGroupDraft.trim()
                    if (grp === "") {
                        grp = control.defaultGroup
                    }
                    var per = control.selectedPeriodDraft.trim()
                    if (per === "") {
                        per = scheduleManager.period
                    }
                    control.requestDownload(grp, per)
                }
            }

            Text {
                visible: scheduleManager.statusMessage !== ""
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                text: scheduleManager.statusMessage
                color: "#f87171"
                font.pixelSize: Math.round(12 * control.uiScale)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: i18n.t("created_by")
                font.bold: true
                font.pixelSize: Math.round(13 * control.uiScale)
                color: Theme.textPrimary
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            Rectangle {
                Layout.fillWidth: true
                radius: 8
                color: Theme.surfaceAlt
                border.color: Theme.border
                border.width: 1.5
                implicitHeight: authorsCol.implicitHeight + 16

                ColumnLayout {
                    id: authorsCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: i18n.t("author_1_group")
                            font.pixelSize: Math.round(12 * control.uiScale)
                            color: Theme.textSecondary
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Text {
                            text: i18n.t("author_1_name")
                            font.bold: true
                            font.pixelSize: Math.round(12 * control.uiScale)
                            color: Theme.textPrimary
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: i18n.t("author_2_group")
                            font.pixelSize: Math.round(12 * control.uiScale)
                            color: Theme.textSecondary
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Text {
                            text: i18n.t("author_2_name")
                            font.bold: true
                            font.pixelSize: Math.round(12 * control.uiScale)
                            color: Theme.textPrimary
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { icon: "../icons/telegram.svg", url: "https://t.me/NischevoTeam" },
                    { icon: "../icons/github.svg", url: "https://github.com/T12ASH/guiLessonShowerForBSTU" },
                    { icon: "../icons/codeberg.svg", url: "https://codeberg.org/overlord_zpyxkhtnvorplimbex/cliLessonShowerForBSTU" }
                ]

                Button {
                    id: linkBtn
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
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
                        Image {
                            anchors.centerIn: parent
                            width: Math.round(20 * control.uiScale)
                            height: Math.round(20 * control.uiScale)
                            source: modelData.icon
                            fillMode: Image.PreserveAspectFit
                            mipmap: true
                        }
                    }

                    background: Rectangle {
                        color: linkBtn.pressed ? Theme.surfaceRaised : (linkBtn.hovered ? Theme.hoverSurface : Theme.surfaceAlt)
                        radius: 8
                        border.color: linkBtn.pressed ? Theme.accent : (linkBtn.hovered ? Theme.borderStrong : Theme.border)
                        border.width: 1.5
                    }

                    onClicked: {
                        Qt.openUrlExternally(modelData.url)
                    }
                }
            }
        }
    }
}
}

    Button {
        id: langSwitchBtn
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 16
        anchors.rightMargin: 16
        z: 100
        width: Math.round(40 * control.uiScale)
        height: Math.round(40 * control.uiScale)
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
            Image {
                anchors.centerIn: parent
                width: Math.round(22 * control.uiScale)
                height: Math.round(22 * control.uiScale)
                source: "../icons/switchLang.svg"
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }
        }

        background: Rectangle {
            color: langSwitchBtn.pressed ? Theme.surfaceRaised : (langSwitchBtn.hovered ? Theme.hoverSurface : Theme.surfaceAlt)
            radius: 8
            border.color: (langSwitchBtn.pressed || setupLangPopup.opened) ? Theme.accent : (langSwitchBtn.hovered ? Theme.borderStrong : Theme.border)
            border.width: 1.5
        }

        onClicked: setupLangPopup.open()

        Popup {
            id: setupLangPopup
            parent: langSwitchBtn
            scale: scheduleManager.uiScalePercent / 100
            transformOrigin: Popup.TopLeft
            x: langSwitchBtn.width - width
            y: langSwitchBtn.height + 6
            width: Math.round(150 * control.uiScale)
            z: 100
            padding: 6
            modal: true
            dim: false
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

            background: Rectangle {
                color: Theme.surface
                radius: 10
                border.color: Theme.border
                border.width: 1.5
            }

            contentItem: ColumnLayout {
                spacing: 4

                Repeater {
                    model: [
                        { code: "ru", name: "Русский", short: "RU" },
                        { code: "en", name: "English", short: "EN" },
                        { code: "de", name: "Deutsch", short: "DE" },
                        { code: "fr", name: "Français", short: "FR" }
                    ]

                    Button {
                        id: setupLangItemBtn
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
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
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    elide: Text.ElideRight
                                    Layout.preferredWidth: 0
                                    Layout.minimumWidth: 0
                                    text: modelData.name
                                    font.bold: (i18n.lang === modelData.code)
                                    font.pixelSize: Math.round(13 * control.uiScale)
                                    color: (i18n.lang === modelData.code) ? Theme.textPrimary : Theme.textSecondary
                                    Layout.fillWidth: true
                                    verticalAlignment: Text.AlignVCenter
                                }

                                Text {
                                    elide: Text.ElideRight
                                    text: modelData.short
                                    font.bold: true
                                    font.pixelSize: Math.round(11 * control.uiScale)
                                    color: (i18n.lang === modelData.code) ? Theme.accent : Theme.textTertiary
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }

                        background: Rectangle {
                            color: setupLangItemBtn.pressed ? Theme.surfaceRaised : (setupLangItemBtn.hovered ? Theme.hoverSurface : (i18n.lang === modelData.code ? Theme.surfaceRaised : "transparent"))
                            radius: 6
                        }

                        onClicked: {
                            scheduleManager.setLanguage(modelData.code)
                            setupLangPopup.close()
                        }
                    }
                }
            }
        }
    }
}
