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
    height: Math.min(parent ? (parent.height - 48) / zoom : 460, 480)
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
    property string selectedGroup: ""
    property string groupSearchQuery: ""
    signal groupSelected(string groupName)

    readonly property var filteredGroups: {
        var all = scheduleManager.availableGroups
        var q = groupSearchQuery.trim().toLowerCase()
        if (q === "") return all
        var res = []
        for (var i = 0; i < all.length; ++i) {
            if (all[i].toLowerCase().indexOf(q) !== -1) {
                res.push(all[i])
            }
        }
        return res
    }

    onOpened: {
        searchDebounce.stop()
        groupSearchQuery = ""
        groupSearchInput.text = ""
    }

    background: Rectangle {
        color: Theme.surface
        radius: 16
        border.color: Theme.border
        border.width: 1.5
    }

    contentItem: ColumnLayout {
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: i18n.t("group")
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
                id: closeGroupPickerBtn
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
                    color: closeGroupPickerBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                    radius: 16
                }
                onClicked: control.close()
            }
        }

        TextField {
            id: groupSearchInput
            inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            color: Theme.textPrimary
            selectedTextColor: Theme.textPrimary
            selectionColor: Theme.accent
            palette.text: Theme.textPrimary
            font.pixelSize: Math.round(14 * control.uiScale)
            leftPadding: 12
            rightPadding: 12
            topPadding: 0
            bottomPadding: 0
            verticalAlignment: TextInput.AlignVCenter

            Text {
                text: i18n.t("group_placeholder")
                color: Theme.textTertiary
                font: groupSearchInput.font
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                visible: !groupSearchInput.text && !groupSearchInput.inputMethodComposing
            }

            background: Rectangle {
                color: Theme.inputColor
                radius: 8
                border.color: groupSearchInput.activeFocus ? Theme.accent : Theme.border
                border.width: 1.5
            }
            onTextChanged: searchDebounce.restart()
        }

        Timer {
            id: searchDebounce
            interval: 150
            onTriggered: control.groupSearchQuery = groupSearchInput.text
        }

        Button {
            id: useCustomGroupBtn
            visible: control.groupSearchQuery.trim() !== "" && control.filteredGroups.indexOf(control.groupSearchQuery.trim()) === -1
            Layout.fillWidth: true
            Layout.preferredHeight: 38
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
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    text: "+ " + control.groupSearchQuery.trim()
                    color: Theme.onAccent
                    font.bold: true
                    font.pixelSize: Math.round(13 * control.uiScale)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
            }
            background: Rectangle {
                color: useCustomGroupBtn.pressed ? Theme.accentPressed : Theme.accent
                radius: 8
            }
            onClicked: {
                var clean = control.groupSearchQuery.trim()
                scheduleManager.addCustomGroup(clean)
                control.groupSelected(clean)
                control.close()
            }
        }

        ColumnLayout {
            visible: scheduleManager.isLoadingMeta && scheduleManager.availableGroups.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            BusyIndicator {
                Layout.alignment: Qt.AlignHCenter
                running: true
            }

            Text {
                Layout.fillWidth: true
                text: i18n.t("loading_groups")
                font.pixelSize: Math.round(13 * control.uiScale)
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
            }
        }

        ListView {
            id: groupListView
            reuseItems: true
            visible: scheduleManager.availableGroups.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: control.filteredGroups

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            delegate: Rectangle {
                id: grpItemRow
                width: groupListView.width
                height: 42
                radius: 8
                readonly property bool isSelected: modelData === control.selectedGroup
                readonly property bool isCustom: scheduleManager.customGroups.indexOf(modelData) !== -1
                color: isSelected ? Theme.accent : (rowMouseArea.pressed ? Theme.surfaceRaised : Theme.inputColor)
                border.color: isSelected ? Theme.accent : Theme.surfaceRaised

                MouseArea {
                    id: rowMouseArea
                    anchors.fill: parent
                    onClicked: {
                        control.groupSelected(modelData)
                        control.close()
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        text: modelData
                        color: grpItemRow.isSelected ? Theme.onAccent : Theme.textBody
                        font.bold: grpItemRow.isSelected
                        font.pixelSize: Math.round(14 * control.uiScale)
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        Layout.minimumWidth: 0
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }

                    Text {
                        visible: grpItemRow.isSelected
                        text: "✓"
                        color: Theme.onAccent
                        font.bold: true
                        font.pixelSize: Math.round(15 * control.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Button {
                        id: removeCustomBtn
                        visible: grpItemRow.isCustom
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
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
                        Layout.alignment: Qt.AlignVCenter

                        contentItem: Item {
                            Image {
                                anchors.centerIn: parent
                                width: 11
                                height: 11
                                source: "../icons/close.svg"
                                fillMode: Image.PreserveAspectFit
                                mipmap: true
                            }
                        }

                        background: Rectangle {
                            color: removeCustomBtn.pressed
                                   ? (grpItemRow.isSelected ? "#33000000" : Theme.borderStrong)
                                   : (grpItemRow.isSelected ? "#22000000" : Theme.surfaceRaised)
                            radius: 14
                        }

                        onClicked: {
                            var removed = modelData
                            scheduleManager.removeCustomGroup(removed)
                            if (control.selectedGroup === removed) {
                                control.groupSelected(scheduleManager.availableGroups.length > 0 ? scheduleManager.availableGroups[0] : "")
                            }
                        }
                    }
                }
            }
        }
    }
}
