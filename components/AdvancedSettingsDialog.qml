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
    property var updater: null

    // Appearance state: the custom accent picker is a small HSV editor.
    property bool customColorExpanded: false
    property real customHue: 348
    property real customSat: 0.87
    property real customVal: 0.88

    signal requestBackgroundPicker()

    function syncCustomFromTheme() {
        var c = Theme.accent
        var h = c.hsvHue
        customHue = h < 0 ? 0 : Math.min(359, Math.round(h * 360))
        customSat = c.hsvSaturation
        customVal = Math.max(0.2, c.hsvValue)
    }

    function applyCustomColor() {
        Theme.setCustomAccent(Qt.hsva(customHue / 360.0, customSat, customVal, 1.0))
    }

    onOpened: {
        Theme.clearError()
        syncCustomFromTheme()
    }

    background: Rectangle {
        color: Theme.surface
        radius: 16
        border.color: Theme.border
        border.width: 1.5
    }

    contentItem: Flickable {
        id: advancedFlick
        clip: true
        implicitHeight: advancedColumn.implicitHeight
        contentWidth: width
        contentHeight: advancedColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: advancedColumn
            width: advancedFlick.width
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
                    text: i18n.t("advanced_settings")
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

            // Interface scale
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: i18n.t("interfaceScale")
                        font.bold: true
                        font.pixelSize: Math.round(13 * control.uiScale)
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        elide: Text.ElideRight
                    }

                    Text {
                        text: Math.round(scaleSlider.value) + "%"
                        font.pixelSize: Math.round(13 * control.uiScale)
                        color: Theme.textSecondary
                    }

                    Button {
                        id: scaleResetBtn
                        text: "100%"
                        visible: scheduleManager.uiScalePercent !== 100
                        Layout.preferredHeight: 28
                        Layout.preferredWidth: 52
                        padding: 0
                        contentItem: Text {
                            elide: Text.ElideRight
                            text: scaleResetBtn.text
                            color: Theme.textPrimary
                            font.pixelSize: Math.round(12 * control.uiScale)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            color: scaleResetBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                            radius: 8
                        }
                        onClicked: scheduleManager.resetUiScale()
                    }
                }

                Slider {
                    id: scaleSlider
                    Layout.fillWidth: true
                    from: 50
                    to: 250
                    stepSize: 5
                    snapMode: Slider.SnapAlways
                    value: scheduleManager.uiScalePercent

                    onPressedChanged: {
                        if (!pressed)
                            scheduleManager.previewUiScale(Math.round(value))
                    }

                    background: Rectangle {
                        x: scaleSlider.leftPadding
                        y: scaleSlider.topPadding + scaleSlider.availableHeight / 2 - height / 2
                        width: scaleSlider.availableWidth
                        height: 4
                        radius: 2
                        color: Theme.surfaceRaised
                        Rectangle {
                            width: scaleSlider.visualPosition * parent.width
                            height: parent.height
                            radius: 2
                            color: Theme.accent
                        }
                    }

                    handle: Rectangle {
                        x: scaleSlider.leftPadding + scaleSlider.visualPosition * (scaleSlider.availableWidth - width)
                        y: scaleSlider.topPadding + scaleSlider.availableHeight / 2 - height / 2
                        width: 22
                        height: 22
                        radius: 11
                        color: scaleSlider.pressed ? Theme.accentHover : Theme.accent
                    }
                }
            }

            // Appearance: button palette + app background
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Image {
                        Layout.preferredWidth: Math.round(18 * control.uiScale)
                        Layout.preferredHeight: Math.round(18 * control.uiScale)
                        source: "../icons/palette.svg"
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                    }

                    Text {
                        text: i18n.t("appearance")
                        font.bold: true
                        font.pixelSize: Math.round(13 * control.uiScale)
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }

                    Button {
                        id: themeResetBtn
                        Layout.preferredHeight: 28
                        Layout.preferredWidth: Math.round(88 * control.uiScale)
                        padding: 0
                        contentItem: Text {
                            elide: Text.ElideRight
                            text: i18n.t("reset_appearance")
                            font.pixelSize: Math.round(11 * control.uiScale)
                            color: Theme.textTertiary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            color: themeResetBtn.pressed ? Theme.surfaceRaised : "transparent"
                            radius: 6
                        }
                        onClicked: {
                            Theme.resetAppearance()
                            control.customColorExpanded = false
                            control.syncCustomFromTheme()
                        }
                    }
                }

                // Theme mode (Dark / Light)
                Rectangle {
                    Layout.fillWidth: true
                    radius: 8
                    color: Theme.inputColor
                    border.color: Theme.border
                    border.width: 1
                    implicitHeight: themeModeCol.implicitHeight + 20
                    Layout.preferredHeight: themeModeCol.implicitHeight + 20

                    ColumnLayout {
                        id: themeModeCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            text: i18n.t("theme_mode")
                            font.pixelSize: Math.round(12 * control.uiScale)
                            color: Theme.textSecondary
                            Layout.fillWidth: true
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Button {
                                id: darkThemeBtn
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                Layout.minimumWidth: 0
                                Layout.preferredHeight: 38
                                padding: 0
                                readonly property bool active: !Theme.isLight

                                contentItem: Item {
                                    Image {
                                        anchors.centerIn: parent
                                        width: Math.round(20 * control.uiScale)
                                        height: Math.round(20 * control.uiScale)
                                        source: "../icons/dark.svg"
                                        fillMode: Image.PreserveAspectFit
                                        mipmap: true
                                    }
                                }

                                background: Rectangle {
                                    color: darkThemeBtn.active
                                           ? Theme.accentSoft
                                           : (darkThemeBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised)
                                    radius: 8
                                    border.color: darkThemeBtn.active ? Theme.accent : Theme.border
                                    border.width: darkThemeBtn.active ? 2 : 1
                                }

                                onClicked: Theme.setThemeMode("dark")
                            }

                            Button {
                                id: lightThemeBtn
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                Layout.minimumWidth: 0
                                Layout.preferredHeight: 38
                                padding: 0
                                readonly property bool active: Theme.isLight

                                contentItem: Item {
                                    Image {
                                        anchors.centerIn: parent
                                        width: Math.round(20 * control.uiScale)
                                        height: Math.round(20 * control.uiScale)
                                        source: "../icons/light.svg"
                                        fillMode: Image.PreserveAspectFit
                                        mipmap: true
                                    }
                                }

                                background: Rectangle {
                                    color: lightThemeBtn.active
                                           ? Theme.accentSoft
                                           : (lightThemeBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised)
                                    radius: 8
                                    border.color: lightThemeBtn.active ? Theme.accent : Theme.border
                                    border.width: lightThemeBtn.active ? 2 : 1
                                }

                                onClicked: Theme.setThemeMode("light")
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    radius: 8
                    color: Theme.inputColor
                    border.color: Theme.border
                    border.width: 1
                    implicitHeight: accentCol.implicitHeight + 20

                    ColumnLayout {
                        id: accentCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: i18n.t("accent_color")
                                font.pixelSize: Math.round(12 * control.uiScale)
                                color: Theme.textSecondary
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: Theme.accentHex
                                font.pixelSize: Math.round(11 * control.uiScale)
                                color: Theme.textTertiary
                            }
                        }

                        GridLayout {
                            Layout.alignment: Qt.AlignHCenter
                            columns: 6
                            rowSpacing: 8
                            columnSpacing: 8

                            Repeater {
                                model: Theme.presets

                                Item {
                                    Layout.preferredWidth: Math.round(34 * control.uiScale)
                                    Layout.preferredHeight: Math.round(34 * control.uiScale)

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: width / 2
                                        color: modelData.color
                                        border.width: 2
                                        border.color: Theme.accentId === modelData.id ? Theme.textPrimary : "transparent"

                                        Behavior on border.color {
                                            ColorAnimation { duration: 120 }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Theme.setAccentId(modelData.id)
                                            control.syncCustomFromTheme()
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: Math.round(34 * control.uiScale)

                            RowLayout {
                                anchors.fill: parent
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: Math.round(34 * control.uiScale)
                                    Layout.preferredHeight: Math.round(34 * control.uiScale)
                                    radius: width / 2
                                    border.width: 2
                                    border.color: Theme.accentId === "custom" ? Theme.textPrimary : Theme.border
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: "#f43f5e" }
                                        GradientStop { position: 0.3; color: "#f59e0b" }
                                        GradientStop { position: 0.55; color: "#22c55e" }
                                        GradientStop { position: 0.78; color: "#3b82f6" }
                                        GradientStop { position: 1.0; color: "#a855f7" }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 0
                                    text: i18n.t("custom_color")
                                    font.pixelSize: Math.round(12 * control.uiScale)
                                    color: Theme.textSecondary
                                    elide: Text.ElideRight
                                    verticalAlignment: Text.AlignVCenter
                                }

                                Image {
                                    Layout.preferredWidth: 12
                                    Layout.preferredHeight: 12
                                    source: "../icons/arrow_down.svg"
                                    rotation: control.customColorExpanded ? 180 : 0
                                    fillMode: Image.PreserveAspectFit
                                    mipmap: true

                                    Behavior on rotation {
                                        NumberAnimation { duration: 120 }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (!control.customColorExpanded)
                                        control.syncCustomFromTheme()
                                    control.customColorExpanded = !control.customColorExpanded
                                }
                            }
                        }

                        ColumnLayout {
                            visible: control.customColorExpanded
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: i18n.t("hue")
                                    font.pixelSize: Math.round(11 * control.uiScale)
                                    color: Theme.textTertiary
                                    Layout.preferredWidth: Math.round(74 * control.uiScale)
                                    elide: Text.ElideRight
                                }

                                HueSlider {
                                    id: hueSlider
                                    Layout.fillWidth: true
                                    value: control.customHue
                                    onMoved: {
                                        control.customHue = value
                                        control.applyCustomColor()
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: i18n.t("saturation")
                                    font.pixelSize: Math.round(11 * control.uiScale)
                                    color: Theme.textTertiary
                                    Layout.preferredWidth: Math.round(74 * control.uiScale)
                                    elide: Text.ElideRight
                                }

                                ThemeSlider {
                                    id: satSlider
                                    Layout.fillWidth: true
                                    from: 0
                                    to: 100
                                    value: control.customSat * 100
                                    trackFrom: Qt.hsva(control.customHue / 360, 0, control.customVal, 1)
                                    trackTo: Qt.hsva(control.customHue / 360, 1, control.customVal, 1)
                                    onMoved: {
                                        control.customSat = value / 100
                                        control.applyCustomColor()
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: i18n.t("brightness")
                                    font.pixelSize: Math.round(11 * control.uiScale)
                                    color: Theme.textTertiary
                                    Layout.preferredWidth: Math.round(74 * control.uiScale)
                                    elide: Text.ElideRight
                                }

                                ThemeSlider {
                                    id: valSlider
                                    Layout.fillWidth: true
                                    from: 20
                                    to: 100
                                    value: control.customVal * 100
                                    trackFrom: "#000000"
                                    trackTo: Qt.hsva(control.customHue / 360, control.customSat, 1, 1)
                                    onMoved: {
                                        control.customVal = value / 100
                                        control.applyCustomColor()
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    radius: 8
                    color: Theme.inputColor
                    border.color: Theme.border
                    border.width: 1
                    implicitHeight: bgCol.implicitHeight + 20

                    ColumnLayout {
                        id: bgCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Image {
                                Layout.preferredWidth: Math.round(16 * control.uiScale)
                                Layout.preferredHeight: Math.round(16 * control.uiScale)
                                source: "../icons/image.svg"
                                fillMode: Image.PreserveAspectFit
                                mipmap: true
                            }

                            Text {
                                text: i18n.t("background")
                                font.pixelSize: Math.round(12 * control.uiScale)
                                color: Theme.textSecondary
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: Theme.backgroundId === "image"
                                text: i18n.t("background_custom")
                                font.pixelSize: Math.round(11 * control.uiScale)
                                color: Theme.accent
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Button {
                                id: chooseBgBtn
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                padding: 0
                                contentItem: Text {
                                    elide: Text.ElideRight
                                    text: i18n.t("background_choose")
                                    font.pixelSize: Math.round(12 * control.uiScale)
                                    color: Theme.textPrimary
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                background: Rectangle {
                                    color: chooseBgBtn.pressed ? Theme.surfaceRaised : Theme.surfaceAlt
                                    radius: 8
                                    border.color: chooseBgBtn.pressed ? Theme.accent : Theme.border
                                    border.width: 1
                                }
                                onClicked: control.requestBackgroundPicker()
                            }

                            Button {
                                id: removeBgBtn
                                visible: Theme.hasBackground
                                Layout.preferredWidth: Math.round(96 * control.uiScale)
                                Layout.preferredHeight: 36
                                padding: 0
                                contentItem: Text {
                                    elide: Text.ElideRight
                                    text: i18n.t("background_remove")
                                    font.pixelSize: Math.round(12 * control.uiScale)
                                    color: Theme.textTertiary
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                background: Rectangle {
                                    color: removeBgBtn.pressed ? Theme.surfaceRaised : "transparent"
                                    radius: 8
                                    border.color: Theme.border
                                    border.width: 1
                                }
                                onClicked: Theme.clearBackground()
                            }
                        }

                        Text {
                            visible: Theme.lastError !== ""
                            Layout.fillWidth: true
                            text: i18n.t("background_error")
                            font.pixelSize: Math.round(11 * control.uiScale)
                            color: "#f87171"
                            wrapMode: Text.WordWrap
                        }

                        ColumnLayout {
                            visible: Theme.hasBackground
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: i18n.t("background_opacity")
                                    font.pixelSize: Math.round(11 * control.uiScale)
                                    color: Theme.textTertiary
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: Math.round(Theme.backgroundOpacity * 100) + "%"
                                    font.pixelSize: Math.round(11 * control.uiScale)
                                    color: Theme.textTertiary
                                }
                            }

                            ThemeSlider {
                                Layout.fillWidth: true
                                from: 15
                                to: 100
                                value: Theme.backgroundOpacity * 100
                                trackFrom: "#15151a"
                                trackTo: "#e4e4e7"
                                onMoved: Theme.setBackgroundOpacity(value / 100)
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Layout.topMargin: 4

                                Text {
                                    text: i18n.t("background_dim")
                                    font.pixelSize: Math.round(11 * control.uiScale)
                                    color: Theme.textTertiary
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: Math.round(Theme.backgroundDim * 100) + "%"
                                    font.pixelSize: Math.round(11 * control.uiScale)
                                    color: Theme.textTertiary
                                }
                            }

                            ThemeSlider {
                                Layout.fillWidth: true
                                from: 0
                                to: 85
                                value: Theme.backgroundDim * 100
                                trackFrom: "#000000"
                                trackTo: "#4b4b55"
                                onMoved: Theme.setBackgroundDim(value / 100)
                            }
                        }
                    }
                }
            }

            // App update section
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Image {
                        Layout.preferredWidth: Math.round(18 * control.uiScale)
                        Layout.preferredHeight: Math.round(18 * control.uiScale)
                        source: "../icons/updater.svg"
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                    }

                    Text {
                        text: i18n.t("app_update")
                        font.bold: true
                        font.pixelSize: Math.round(13 * control.uiScale)
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Text {
                        text: control.updater ? control.updater.currentVersion : ""
                        font.pixelSize: Math.round(12 * control.uiScale)
                        color: Theme.textSecondary
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    radius: 8
                    color: Theme.inputColor
                    border.color: (control.updater && control.updater.updateReady) ? "#34d399" : Theme.border
                    border.width: 1.5
                    implicitHeight: updateCardCol.implicitHeight + 16

                    ColumnLayout {
                        id: updateCardCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                Layout.fillWidth: true
                                text: {
                                    if (!control.updater) return ""
                                    if (control.updater.isChecking) return i18n.t("checking_updates")
                                    if (control.updater.isDownloading) return i18n.t("downloading_update") + " (" + Math.round(control.updater.downloadProgress * 100) + "%)"
                                    if (control.updater.updateReady) return i18n.t("new_version_available") + control.updater.newVersion
                                    if (control.updater.awaitingDownloadConsent) return i18n.t("new_version_available") + control.updater.newVersion
                                    if (control.updater.hasCriticalError) return i18n.t("critical_update_error")
                                    if (control.updater.statusMessage === "Update cache cleared.") return i18n.t("cache_cleared")
                                    if (control.updater.statusMessage === "Application is up-to-date.") return i18n.t("up_to_date")
                                    if (control.updater.statusMessage === "Update declined.") return i18n.t("up_to_date")
                                    if (control.updater.statusMessage === "Update skipped.") return i18n.t("update_skipped")
                                    if (control.updater.statusMessage !== "") return control.updater.statusMessage
                                    return i18n.t("up_to_date")
                                }
                                font.pixelSize: Math.round(12 * control.uiScale)
                                color: {
                                    if (!control.updater) return Theme.textSecondary
                                    if (control.updater.updateReady || control.updater.awaitingDownloadConsent) return "#34d399"
                                    if (control.updater.hasCriticalError) return "#f87171"
                                    return Theme.textSecondary
                                }
                                wrapMode: Text.WordWrap
                            }
                        }

                        RowLayout {
                            visible: control.updater && control.updater.hasCriticalError
                            Layout.fillWidth: true
                            spacing: 8

                            Button {
                                id: criticalOpenReleasesBtn
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                padding: 0
                                contentItem: Item {
                                    Text {
                                        elide: Text.ElideRight
                                        anchors.fill: parent
                                        text: i18n.t("open_releases")
                                        font.bold: true
                                        font.pixelSize: Math.round(12 * control.uiScale)
                                        color: Theme.onAccent
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                background: Rectangle {
                                    color: criticalOpenReleasesBtn.pressed ? Theme.accentPressed : Theme.accent
                                    radius: 6
                                }
                                onClicked: {
                                    const url = (control.updater && control.updater.releasePage !== "")
                                        ? control.updater.releasePage
                                        : "https://github.com/T12ASH/guiLessonShowerForBSTU/releases"
                                    Qt.openUrlExternally(url)
                                }
                            }

                            Button {
                                id: criticalResetBtn
                                Layout.preferredWidth: Math.round(110 * control.uiScale)
                                Layout.preferredHeight: 32
                                padding: 0
                                contentItem: Item {
                                    Text {
                                        elide: Text.ElideRight
                                        anchors.fill: parent
                                        text: i18n.t("reset_errors")
                                        font.pixelSize: Math.round(11 * control.uiScale)
                                        color: Theme.textSecondary
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                                background: Rectangle {
                                    color: criticalResetBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                                    radius: 6
                                }
                                onClicked: {
                                    if (control.updater) control.updater.resetFailureCount()
                                }
                            }
                        }

                        ProgressBar {
                            visible: control.updater && control.updater.isDownloading
                            Layout.fillWidth: true
                            from: 0.0
                            to: 1.0
                            value: control.updater ? control.updater.downloadProgress : 0.0
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Button {
                                id: checkOrInstallBtn
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                padding: 0
                                enabled: control.updater && !control.updater.isChecking && !control.updater.isDownloading

                                contentItem: Item {
                                    Text {
                                        elide: Text.ElideRight
                                        anchors.fill: parent
                                        text: {
                                            if (!control.updater) return ""
                                            if (control.updater.updateReady) return i18n.t("install_now")
                                            if (control.updater.awaitingDownloadConsent) return i18n.t("download")
                                            if (control.updater.isChecking) return i18n.t("loading")
                                            return i18n.t("check_updates")
                                        }
                                        font.bold: true
                                        font.pixelSize: Math.round(12 * control.uiScale)
                                        color: Theme.textPrimary
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                background: Rectangle {
                                    color: {
                                        if (control.updater && (control.updater.updateReady || control.updater.awaitingDownloadConsent)) {
                                            return checkOrInstallBtn.pressed ? "#059669" : "#10b981"
                                        }
                                        return checkOrInstallBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                                    }
                                    radius: 6
                                }

                                onClicked: {
                                    if (!control.updater) return
                                    if (control.updater.updateReady) {
                                        control.updater.installUpdate()
                                    } else if (control.updater.awaitingDownloadConsent) {
                                        control.updater.agreeToDownload()
                                    } else {
                                        control.updater.checkForUpdates(true)
                                    }
                                }
                            }

                            Button {
                                id: clearUpdateCacheBtn
                                Layout.preferredWidth: Math.round(100 * control.uiScale)
                                Layout.preferredHeight: 36
                                padding: 0
                                enabled: control.updater && !control.updater.isDownloading && (control.updater.hasCache || control.updater.updateReady || control.updater.updateFilePath !== "")

                                contentItem: Item {
                                    Text {
                                        anchors.fill: parent
                                        text: i18n.t("clear_cache")
                                        font.pixelSize: Math.round(11 * control.uiScale)
                                        color: clearUpdateCacheBtn.enabled ? "#ef4444" : "#52525b"
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        elide: Text.ElideRight
                                    }
                                }

                                background: Rectangle {
                                    color: clearUpdateCacheBtn.pressed ? Theme.surfaceRaised : "transparent"
                                    border.color: clearUpdateCacheBtn.enabled ? Theme.accentBorder : Theme.surfaceRaised
                                    border.width: 1
                                    radius: 6
                                }

                                onClicked: {
                                    if (control.updater) {
                                        control.updater.cleanCache()
                                    }
                                }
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
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                Layout.minimumWidth: 0
                                text: i18n.t("receive_test_versions")
                                font.pixelSize: Math.round(12 * control.uiScale)
                                color: Theme.textBody
                                wrapMode: Text.WordWrap
                                verticalAlignment: Text.AlignVCenter

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: control.updater !== null && control.updater !== undefined
                                    onClicked: {
                                        control.updater.setReceiveTestVersions(!receiveTestSwitch.checked)
                                    }
                                }
                            }

                            Switch {
                                id: receiveTestSwitch
                                Layout.preferredWidth: Math.round(42 * control.uiScale)
                                Layout.preferredHeight: Math.round(24 * control.uiScale)
                                Layout.minimumWidth: Layout.preferredWidth
                                Layout.maximumWidth: Layout.preferredWidth
                                Layout.alignment: Qt.AlignVCenter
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
                                spacing: 0
                                checked: control.updater ? control.updater.receiveTestVersions : false
                                enabled: control.updater !== null && control.updater !== undefined
                                hoverEnabled: true

                                indicator: Rectangle {
                                    x: 0
                                    y: 0
                                    width: receiveTestSwitch.width
                                    height: receiveTestSwitch.height
                                    radius: height / 2
                                    color: receiveTestSwitch.checked ? Theme.accent : Theme.surfaceRaised
                                    border.color: receiveTestSwitch.checked
                                                  ? Theme.accentHover
                                                  : (receiveTestSwitch.hovered ? "#52525b" : Theme.borderStrong)
                                    border.width: 1

                                    Behavior on color {
                                        ColorAnimation { duration: 150 }
                                    }

                                    Rectangle {
                                        x: receiveTestSwitch.checked ? parent.width - width - 3 : 3
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.height - 6
                                        height: width
                                        radius: width / 2
                                        color: receiveTestSwitch.checked ? Theme.textPrimary : Theme.textSecondary

                                        Behavior on x {
                                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }

                                contentItem: Item {
                                    implicitWidth: 0
                                    implicitHeight: 0
                                }

                                onToggled: {
                                    if (control.updater) {
                                        control.updater.setReceiveTestVersions(checked)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
