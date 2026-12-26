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
    height: Math.min(implicitHeight, parent ? (parent.height - 48) / zoom : 600)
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
    property string defaultGroup: "О-25-ИСТ-ииап-Б"
    property string selectedGroupDraft: ""
    property string selectedPeriodDraft: ""
    property var updater: null

    signal requestGroupPicker()
    signal requestPeriodPicker()
    signal requestTeacherSearch()
    signal requestUsefulLinks()
    signal requestAdvancedSettings()

    onOpened: {
        scheduleManager.onSettingsOpened()
    }

    onClosed: {
        langPopup.close()
    }

    background: Rectangle {
        color: Theme.surface
        radius: 16
        border.color: Theme.border
        border.width: 1.5
    }

    contentItem: Flickable {
        id: settingsFlick
        clip: true
        implicitHeight: settingsColumn.implicitHeight
        contentWidth: width
        contentHeight: settingsColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: settingsColumn
            width: settingsFlick.width
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Image {
                    Layout.preferredWidth: 20
                    Layout.preferredHeight: 20
                    source: "../icons/settings.svg"
                    fillMode: Image.PreserveAspectFit
                }

                Text {
                    text: i18n.t("group_settings")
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
                    id: dialogCloseBtn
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
                        color: dialogCloseBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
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

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: i18n.t("languages")
                    font.bold: true
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                    Layout.preferredWidth: 0
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

                Button {
                    id: langDropdownBtn
                    Layout.preferredWidth: Math.round(92 * control.uiScale)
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
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 6

                            Text {
                                elide: Text.ElideRight
                                Layout.preferredWidth: 0
                                Layout.minimumWidth: 0
                                text: (i18n.lang ? i18n.lang.toUpperCase() : "RU")
                                font.bold: true
                                font.pixelSize: Math.round(13 * control.uiScale)
                                color: Theme.textPrimary
                                Layout.fillWidth: true
                                verticalAlignment: Text.AlignVCenter
                            }

                            Image {
                                Layout.preferredWidth: 12
                                Layout.preferredHeight: 12
                                source: "../icons/arrow_down.svg"
                                fillMode: Image.PreserveAspectFit
                                mipmap: true
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }

                    background: Rectangle {
                        color: Theme.inputColor
                        radius: 8
                        border.color: (langDropdownBtn.pressed || langPopup.opened) ? Theme.accent : (langDropdownBtn.hovered ? Theme.borderStrong : Theme.border)
                        border.width: 1.5
                    }

                    onClicked: langPopup.open()

                    Popup {
                        id: langPopup
                        focus: true
                        parent: langDropdownBtn
                        scale: control.zoom
                        transformOrigin: Popup.TopLeft
                        x: langDropdownBtn.width - width
                        y: langDropdownBtn.height + 4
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
                                    id: langItemBtn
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
                                        color: langItemBtn.pressed ? Theme.surfaceRaised : (langItemBtn.hovered ? Theme.hoverSurface : (i18n.lang === modelData.code ? Theme.surfaceRaised : "transparent"))
                                        radius: 6
                                    }

                                    onClicked: {
                                        scheduleManager.setLanguage(modelData.code)
                                        langPopup.close()
                                    }
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: i18n.t("group")
                    font.bold: true
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                    Layout.preferredWidth: 0
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }

                Button {
                    id: dialogGroupSelectorBtn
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
                        color: Theme.inputColor
                        radius: 8
                        border.color: dialogGroupSelectorBtn.pressed ? Theme.accent : Theme.border
                        border.width: 1.5
                    }

                    onClicked: control.requestGroupPicker()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: i18n.t("period")
                    font.bold: true
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                    Layout.preferredWidth: 0
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }

                Button {
                    id: dialogPeriodSelectorBtn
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
                        color: Theme.inputColor
                        radius: 8
                        border.color: dialogPeriodSelectorBtn.pressed ? Theme.accent : Theme.border
                        border.width: 1.5
                    }

                    onClicked: control.requestPeriodPicker()
                }
            }

            Button {
                id: teacherSearchBtn
                Layout.fillWidth: true
                Layout.preferredHeight: 44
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
                            text: i18n.t("teacher_search")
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
                    color: teacherSearchBtn.pressed
                           ? Theme.surfaceRaised
                           : (teacherSearchBtn.hovered ? Theme.hoverSurface : Theme.inputColor)
                    radius: 8
                    border.color: teacherSearchBtn.pressed
                                  ? Theme.accent
                                  : (teacherSearchBtn.hovered ? Theme.borderStrong : Theme.border)
                    border.width: 1.5
                }

                onClicked: control.requestTeacherSearch()
            }

            Button {
                id: usefulLinksBtn
                Layout.fillWidth: true
                Layout.preferredHeight: 44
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
                            text: i18n.t("useful_links")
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
                    color: usefulLinksBtn.pressed
                           ? Theme.surfaceRaised
                           : (usefulLinksBtn.hovered ? Theme.hoverSurface : Theme.inputColor)
                    radius: 8
                    border.color: usefulLinksBtn.pressed
                                  ? Theme.accent
                                  : (usefulLinksBtn.hovered ? Theme.borderStrong : Theme.border)
                    border.width: 1.5
                }

                onClicked: control.requestUsefulLinks()
            }


            Button {
                id: advancedSettingsBtn
                Layout.fillWidth: true
                Layout.preferredHeight: 44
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
                            text: i18n.t("advanced_settings")
                            color: Theme.textPrimary
                            font.bold: true
                            font.pixelSize: Math.round(13 * control.uiScale)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Rectangle {
                            visible: control.updater && (control.updater.updateReady || control.updater.awaitingDownloadConsent || control.updater.hasCriticalError)
                            Layout.preferredWidth: 8
                            Layout.preferredHeight: 8
                            radius: 4
                            color: (control.updater && control.updater.hasCriticalError) ? "#f87171" : "#34d399"
                            Layout.alignment: Qt.AlignVCenter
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
                    color: advancedSettingsBtn.pressed
                           ? Theme.surfaceRaised
                           : (advancedSettingsBtn.hovered ? Theme.hoverSurface : Theme.inputColor)
                    radius: 8
                    border.color: advancedSettingsBtn.pressed
                                  ? Theme.accent
                                  : (advancedSettingsBtn.hovered ? Theme.borderStrong : Theme.border)
                    border.width: 1.5
                }

                onClicked: control.requestAdvancedSettings()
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
                            color: linkBtn.pressed ? Theme.surfaceRaised : (linkBtn.hovered ? Theme.hoverSurface : Theme.inputColor)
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

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 10

                Button {
                    id: dialogCancelBtn
                    Layout.preferredWidth: Math.round(96 * control.uiScale)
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
                        Text {
                            elide: Text.ElideRight
                            anchors.fill: parent
                            text: i18n.t("cancel")
                            font.pixelSize: Math.round(14 * control.uiScale)
                            color: Theme.textSecondary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    background: Rectangle {
                        color: dialogCancelBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                        radius: 8
                    }

                    onClicked: control.close()
                }

                Button {
                    id: dialogSaveBtn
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
                        Text {
                            elide: Text.ElideRight
                            anchors.fill: parent
                            text: i18n.t("save")
                            font.bold: true
                            font.pixelSize: Math.round(14 * control.uiScale)
                            color: Theme.onAccent
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    background: Rectangle {
                        color: dialogSaveBtn.pressed ? Theme.accentPressed : Theme.accent
                        radius: 8
                    }

                    onClicked: {
                        var grp = control.selectedGroupDraft.trim()
                        var per = control.selectedPeriodDraft.trim()
                        if (grp !== "") scheduleManager.setGroup(grp)
                        if (per !== "") scheduleManager.setPeriod(per)
                        scheduleManager.refreshSchedule()
                        control.close()
                    }
                }
            }
        }
    }
}