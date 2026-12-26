import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Dialogs
import "Translations.js" as Translations

ApplicationWindow {
    id: root
    visible: true
    readonly property bool isMobile: Qt.platform.os === "android" || Qt.platform.os === "ios"
    width: isMobile ? Screen.width : Math.min(480, Screen.desktopAvailableWidth > 0 ?
        Screen.desktopAvailableWidth : 480)
    height: isMobile ? Screen.height : Math.min(720, Screen.desktopAvailableHeight > 0 ?
        Screen.desktopAvailableHeight : 720)
    minimumWidth: isMobile ? 0 : 260
    minimumHeight: isMobile ? 0 : 420
    title: i18n.t("title")
    color: Theme.windowColor
    palette.window: Theme.windowColor
    palette.windowText: Theme.textPrimary
    palette.base: Theme.inputColor
    palette.text: Theme.textPrimary
    palette.placeholderText: Theme.textTertiary
    palette.button: Theme.surfaceRaised
    palette.buttonText: Theme.textPrimary
    palette.highlight: Theme.accent
    palette.highlightedText: Theme.onAccent

    readonly property real zoom: scheduleManager.uiScalePercent / 100
    readonly property real logicalWidth: root.width / root.zoom

    readonly property bool isCompact: root.logicalWidth < 430
    readonly property real uiScale: Math.min(1.0, Math.max(0.80, root.logicalWidth / 390.0))

    readonly property string defaultGroup: "О-25-ИСТ-ииап-Б"

    property string selectedGroupDraft: scheduleManager.group !== "" ? scheduleManager.group : defaultGroup
    property string selectedPeriodDraft: scheduleManager.period

    property date currentTime: new Date()

    Timer {
        id: clockTimer
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            root.currentTime = new Date()
        }
    }

    readonly property int realTodayIndex: {
        var jsDay = root.currentTime.getDay()
        return (jsDay === 0) ? 6 : (jsDay - 1)
    }

    property int currentDayIndex: root.realTodayIndex
    readonly property bool isViewingToday: (root.currentDayIndex === root.realTodayIndex && scheduleManager.weekParity === scheduleManager.calculateCurrentWeekParity())

    readonly property var currentDayData: {
        if (scheduleManager.scheduleDays.length > root.currentDayIndex) {
            return scheduleManager.scheduleDays[root.currentDayIndex]
        }
        return null
    }

    ScheduleManager {
        id: scheduleManager

        onRemoteNoticeChanged: {
            if (scheduleManager.hasRemoteNotice) {
                remoteNoticePopup.open()
            }
        }
    }

    Updater {
        id: appUpdater

        onUpdateReadyChanged: {
            if (appUpdater.updateReady) {
                updateDialog.open()
            }
        }

        onAwaitingDownloadConsentChanged: {
            if (appUpdater.awaitingDownloadConsent) {
                updateAskDialog.open()
            } else if (updateAskDialog.opened) {
                updateAskDialog.close()
            }
        }

        onCriticalErrorThresholdReached: {
            updateDialog.open()
        }
    }

    Component.onCompleted: {
        if (!scheduleManager.hasSchedule) {
            scheduleManager.onSettingsOpened()
        }
        appUpdater.checkForUpdates()
        scheduleManager.fetchRemoteNotice()
    }

    QtObject {
        id: i18n
        readonly property string lang: (scheduleManager && scheduleManager.language) ? scheduleManager.language : "ru"

        function t(key) { return Translations.t(lang, key) }
        function dayShort(idx) { return Translations.dayShort(lang, idx) }
        function dayFull(idx) { return Translations.dayFull(lang, idx) }
        function translateType(rawType) { return Translations.translateType(lang, rawType) }
        function formatRoom(room) { return Translations.formatRoom(lang, room) }
    }

    AppBackground {
        id: appBackground
    }

    Item {
        id: scaledRoot
        width: parent.width / root.zoom
        height: parent.height / root.zoom
        scale: root.zoom
        transformOrigin: Item.TopLeft

        SetupScreen {
            id: setupScreen
            visible: !scheduleManager.hasSchedule
            uiScale: root.uiScale
            defaultGroup: root.defaultGroup
            selectedGroupDraft: root.selectedGroupDraft
            selectedPeriodDraft: root.selectedPeriodDraft

            onRequestGroupPicker: groupPickerPopup.open()
            onRequestPeriodPicker: periodPickerPopup.open()
            onRequestRetry: scheduleManager.onSettingsOpened()
            onRequestDownload: function(grp, per) {
                root.selectedGroupDraft = grp
                root.selectedPeriodDraft = per
                scheduleManager.setGroup(grp)
                scheduleManager.setPeriod(per)
                scheduleManager.refreshSchedule()
            }
        }

        ScheduleView {
            id: scheduleView
            visible: scheduleManager.hasSchedule
            uiScale: root.uiScale
            isCompact: root.isCompact
            currentDayIndex: root.currentDayIndex
            isViewingToday: root.isViewingToday
            currentDayData: root.currentDayData
            currentTime: root.currentTime
            updater: appUpdater

            onDaySelected: function(idx) {
                root.currentDayIndex = idx
            }
            onTeacherClicked: function(teacherName) {
                teacherInfoPopup.openForTeacher(teacherName)
            }
            onRequestOpenSettings: {
                root.selectedGroupDraft = scheduleManager.group !== "" ? scheduleManager.group : root.defaultGroup
                root.selectedPeriodDraft = scheduleManager.period
                settingsDialog.open()
            }
        }
    }

    GroupPickerPopup {
        id: groupPickerPopup
        z: 10
        uiScale: root.uiScale
        selectedGroup: root.selectedGroupDraft
        onGroupSelected: function(grpName) {
            root.selectedGroupDraft = grpName
        }
    }

    PeriodPickerPopup {
        id: periodPickerPopup
        z: 10
        uiScale: root.uiScale
        selectedPeriod: root.selectedPeriodDraft
        onPeriodSelected: function(periodCode) {
            root.selectedPeriodDraft = periodCode
        }
    }

    SettingsDialog {
        id: settingsDialog
        uiScale: root.uiScale
        defaultGroup: root.defaultGroup
        selectedGroupDraft: root.selectedGroupDraft
        selectedPeriodDraft: root.selectedPeriodDraft
        updater: appUpdater

        onRequestGroupPicker: groupPickerPopup.open()
        onRequestPeriodPicker: periodPickerPopup.open()
        onRequestTeacherSearch: teacherSearchPopup.open()
        onRequestUsefulLinks: usefulLinksPopup.open()
        onRequestAdvancedSettings: advancedSettingsDialog.open()
    }

    UsefulLinksPopup {
        id: usefulLinksPopup
        z: 15
        uiScale: root.uiScale
    }

    TeacherInfoPopup {
        id: teacherInfoPopup
        z: 16
        uiScale: root.uiScale
        onRequestOpenSchedule: function(teacherName) {
            teacherSearchPopup.openDirectlyForTeacher(teacherName)
        }
    }


    AdvancedSettingsDialog {
        id: advancedSettingsDialog
        z: 15
        uiScale: root.uiScale
        updater: appUpdater

        onRequestBackgroundPicker: backgroundFileDialog.open()
    }

    TeacherSearchPopup {
        id: teacherSearchPopup
        z: 15
        uiScale: root.uiScale
        isCompact: root.isCompact
        periodCode: root.selectedPeriodDraft !== "" ? root.selectedPeriodDraft : scheduleManager.period
        realTodayIndex: root.realTodayIndex
        currentTime: root.currentTime
    }

    FileDialog {
        id: backgroundFileDialog
        title: i18n.t("background_choose")
        fileMode: FileDialog.OpenFile
        nameFilters: [i18n.t("image_files") + " (*.jpg *.jpeg *.png *.webp *.bmp)"]
        onAccepted: Theme.setBackgroundImageFromUrl(selectedFile)
    }

    UpdateDialog {
        id: updateDialog
        z: 20
        uiScale: root.uiScale
        updater: appUpdater
    }

    UpdateAskDialog {
        id: updateAskDialog
        z: 20
        uiScale: root.uiScale
        updater: appUpdater
    }

    RemoteNoticePopup {
        id: remoteNoticePopup
        z: 25
        uiScale: root.uiScale
    }

    ScaleConfirmPopup {
        id: scaleConfirmPopup
        z: 30
    }
}