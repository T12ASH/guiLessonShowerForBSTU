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
    width: Math.min(parent ? (parent.width - 24) / zoom : 360, 400)
    height: Math.min(parent ? (parent.height - 48) / zoom : 540, 580)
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
    property bool isCompact: false
    property string periodCode: ""
    property int realTodayIndex: 0
    property date currentTime: new Date()
    readonly property real zoom: scheduleManager.uiScalePercent / 100
    scale: zoom
    transformOrigin: Popup.TopLeft

    property bool showingSchedule: false
    property string teacherSearchQuery: ""
    property int selectedDayIndex: realTodayIndex
    property string pendingDirectTeacher: ""
    property var currentTeacherInfo: ({ found: false, name: "", email: "", kafedra: "" })
    property bool emailCopiedFeedback: false

    readonly property var filteredTeachers: {
        var all = scheduleManager.availableTeachers
        var q = teacherSearchQuery.trim().toLowerCase().replace(/ё/g, "е")
        if (q === "") return all
        var qParts = q.split(/[\s._]+/).filter(function(p) { return p.length > 0 })
        var res = []
        for (var i = 0; i < all.length; ++i) {
            var cand = all[i].toLowerCase().replace(/ё/g, "е")
            if (cand.indexOf(q) !== -1) {
                res.push(all[i])
                continue
            }
            if (qParts.length >= 2) {
                var cParts = cand.split(/[\s._]+/).filter(function(p) { return p.length > 0 })
                if (cParts.length >= qParts.length && cParts[0].indexOf(qParts[0]) === 0) {
                    var ok = true
                    for (var k = 1; k < qParts.length; ++k) {
                        if (cParts[k].indexOf(qParts[k]) !== 0) {
                            ok = false
                            break
                        }
                    }
                    if (ok) res.push(all[i])
                }
            }
        }
        return res
    }

    readonly property var currentDayLessons: {
        var days = scheduleManager.teacherScheduleDays
        if (!days || days.length <= control.selectedDayIndex) return []
        return days[control.selectedDayIndex].lessons || []
    }

    function openTeacherSchedule(name) {
        var clean = name.trim()
        if (clean === "") return
        control.selectedDayIndex = control.realTodayIndex
        control.currentTeacherInfo = scheduleManager.getTeacherInfo(clean)
        control.emailCopiedFeedback = false
        emailCopiedTimer.stop()
        control.showingSchedule = true
        scheduleManager.fetchTeacherSchedule(clean, control.periodCode)
    }

    Timer {
        id: emailCopiedTimer
        interval: 1600
        onTriggered: control.emailCopiedFeedback = false
    }

    function openDirectlyForTeacher(name) {
        var clean = name ? name.trim() : ""
        if (clean === "") return
        control.pendingDirectTeacher = clean
        control.open()
    }

    onOpened: {
        searchDebounce.stop()
        teacherSearchQuery = ""
        teacherSearchInput.text = ""
        selectedDayIndex = realTodayIndex
        scheduleManager.fetchTeachersForPeriod(control.periodCode)
        if (control.pendingDirectTeacher !== "") {
            var directName = control.pendingDirectTeacher
            control.pendingDirectTeacher = ""
            control.openTeacherSchedule(directName)
        } else {
            showingSchedule = false
        }
    }

    onClosed: {
        searchDebounce.stop()
    }

    background: Rectangle {
        color: Theme.surface
        radius: 16
        border.color: Theme.border
        border.width: 1.5
    }

    contentItem: ColumnLayout {
        Keys.onReleased: function(event) {
            if ((event.key === Qt.Key_Back || event.key === Qt.Key_Escape) && control.showingSchedule) {
                control.showingSchedule = false
                event.accepted = true
            }
        }
        spacing: 10

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                id: backBtn
                visible: control.showingSchedule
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
                        source: "../icons/chevron_left.svg"
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                    }
                }
                background: Rectangle {
                    color: backBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                    radius: 16
                }
                onClicked: control.showingSchedule = false
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                spacing: 1

                Text {
                    text: control.showingSchedule && scheduleManager.selectedTeacher !== ""
                          ? scheduleManager.selectedTeacher
                          : i18n.t("teacher_search")
                    font.bold: true
                    font.pixelSize: Math.round(15 * control.uiScale)
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                    Layout.preferredWidth: 0
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

                Text {
                    visible: control.periodCode !== ""
                    text: scheduleManager.periodLabel(control.periodCode)
                    font.pixelSize: Math.round(11 * control.uiScale)
                    color: Theme.textSecondary
                    Layout.fillWidth: true
                    Layout.preferredWidth: 0
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }
            }

            Button {
                id: closeTeacherPopupBtn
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
                    color: closeTeacherPopupBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                    radius: 16
                }
                onClicked: control.close()
            }
        }

        // === VIEW 1: Search & Teacher List ===
        ColumnLayout {
            visible: !control.showingSchedule
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            TextField {
                id: teacherSearchInput
                inputMethodHints: Qt.ImhNoPredictiveText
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
                    text: i18n.t("teacher_placeholder")
                    color: Theme.textTertiary
                    font: teacherSearchInput.font
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    visible: !teacherSearchInput.text && !teacherSearchInput.inputMethodComposing
                }

                background: Rectangle {
                    color: Theme.inputColor
                    radius: 8
                    border.color: teacherSearchInput.activeFocus ? Theme.accent : Theme.border
                    border.width: 1.5
                }

                onTextChanged: searchDebounce.restart()
                onAccepted: {
                    if (text.trim() !== "") {
                        control.openTeacherSchedule(text.trim())
                    }
                }
            }

            Timer {
                id: searchDebounce
                interval: 150
                onTriggered: control.teacherSearchQuery = teacherSearchInput.text
            }

            Button {
                id: customTeacherBtn
                visible: control.teacherSearchQuery.trim() !== ""
                         && control.filteredTeachers.indexOf(control.teacherSearchQuery.trim()) === -1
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
                        text: "+ " + control.teacherSearchQuery.trim()
                        color: Theme.onAccent
                        font.bold: true
                        font.pixelSize: Math.round(13 * control.uiScale)
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                    }
                }
                background: Rectangle {
                    color: customTeacherBtn.pressed ? Theme.accentPressed : Theme.accent
                    radius: 8
                }
                onClicked: {
                    var name = control.teacherSearchQuery.trim()
                    if (name !== "") {
                        scheduleManager.addCustomTeacher(name)
                        control.openTeacherSchedule(name)
                    }
                }
            }

            ColumnLayout {
                visible: scheduleManager.isLoadingTeachers && scheduleManager.availableTeachers.length === 0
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
                    text: i18n.t("loading_teachers")
                    font.pixelSize: Math.round(13 * control.uiScale)
                    color: Theme.textSecondary
                    horizontalAlignment: Text.AlignHCenter
                }

                Item { Layout.fillHeight: true }
            }

            ColumnLayout {
                visible: !scheduleManager.isLoadingTeachers
                         && scheduleManager.hasTeachersError
                         && scheduleManager.availableTeachers.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                Item { Layout.fillHeight: true }

                Text {
                    Layout.fillWidth: true
                    text: i18n.t("network_error_title")
                    font.bold: true
                    font.pixelSize: Math.round(15 * control.uiScale)
                    color: Theme.textPrimary
                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    Layout.fillWidth: true
                    text: i18n.t("teachers_error_desc")
                    font.pixelSize: Math.round(12 * control.uiScale)
                    color: Theme.textSecondary
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                Button {
                    id: retryTeachersBtn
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
                        color: retryTeachersBtn.pressed ? Theme.accentPressed : Theme.accent
                        radius: 8
                    }
                    onClicked: scheduleManager.fetchTeachersForPeriod(control.periodCode, true)
                }

                Item { Layout.fillHeight: true }
            }

            Text {
                visible: !scheduleManager.isLoadingTeachers
                         && scheduleManager.availableTeachers.length > 0
                         && control.filteredTeachers.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: i18n.t("no_teachers_found")
                font.pixelSize: Math.round(13 * control.uiScale)
                color: Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            ListView {
                id: teacherListView
                reuseItems: true
                visible: control.filteredTeachers.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: control.filteredTeachers

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                delegate: Rectangle {
                    id: teacherItemRow
                    width: teacherListView.width
                    height: 42
                    radius: 8
                    readonly property bool isSelected: modelData === scheduleManager.selectedTeacher
                    readonly property bool isCustom: scheduleManager.customTeachers.indexOf(modelData) !== -1
                    color: isSelected
                           ? Theme.accent
                           : (teacherRowMouseArea.pressed ? Theme.surfaceRaised : Theme.inputColor)
                    border.color: isSelected ? Theme.accent : Theme.surfaceRaised

                    MouseArea {
                        id: teacherRowMouseArea
                        anchors.fill: parent
                        onClicked: control.openTeacherSchedule(modelData)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 8
                        spacing: 8

                        Text {
                            text: modelData
                            color: teacherItemRow.isSelected ? Theme.onAccent : Theme.textBody
                            font.bold: teacherItemRow.isSelected
                            font.pixelSize: Math.round(13 * control.uiScale)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Button {
                            id: removeCustomTeacherBtn
                            visible: teacherItemRow.isCustom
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
                                color: removeCustomTeacherBtn.pressed
                                       ? (teacherItemRow.isSelected ? "#33000000" : Theme.borderStrong)
                                       : (teacherItemRow.isSelected ? "#22000000" : Theme.surfaceRaised)
                                radius: 14
                            }

                            onClicked: scheduleManager.removeCustomTeacher(modelData)
                        }

                        Image {
                            Layout.preferredWidth: 12
                            Layout.preferredHeight: 12
                            Layout.rightMargin: 4
                            source: "../icons/chevron_right.svg"
                            fillMode: Image.PreserveAspectFit
                            mipmap: true
                            opacity: 0.7
                        }
                    }
                }
            }
        }

        // === VIEW 2: Selected Teacher Schedule ===
        ColumnLayout {
            visible: control.showingSchedule
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            // Teacher contact info card (kafedra + email)
            Rectangle {
                visible: Boolean(control.currentTeacherInfo && control.currentTeacherInfo.found)
                Layout.fillWidth: true
                implicitHeight: teacherInfoCol.implicitHeight + 16
                radius: 10
                color: Theme.inputColor
                border.color: Theme.border
                border.width: 1

                ColumnLayout {
                    id: teacherInfoCol
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 4

                    Text {
                        visible: control.currentTeacherInfo && control.currentTeacherInfo.kafedra !== ""
                        text: i18n.t("teacher_kafedra_label") + ": " + (control.currentTeacherInfo ? control.currentTeacherInfo.kafedra : "")
                        font.pixelSize: Math.round(11 * control.uiScale)
                        color: Theme.textSecondary
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    RowLayout {
                        visible: control.currentTeacherInfo && control.currentTeacherInfo.email !== ""
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: control.currentTeacherInfo ? control.currentTeacherInfo.email : ""
                            font.bold: true
                            font.pixelSize: Math.round(12 * control.uiScale)
                            color: Theme.accent
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.minimumWidth: 0
                            verticalAlignment: Text.AlignVCenter
                        }

                        Button {
                            id: tspCopyEmailBtn
                            Layout.preferredHeight: 26
                            Layout.preferredWidth: Math.max(66, tspCopyLabel.implicitWidth + 14)
                            padding: 0
                            leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0

                            contentItem: Text {
                                id: tspCopyLabel
                                text: control.emailCopiedFeedback ? i18n.t("copied") : i18n.t("copy")
                                font.bold: true
                                font.pixelSize: Math.round(11 * control.uiScale)
                                color: Theme.textPrimary
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            background: Rectangle {
                                color: tspCopyEmailBtn.pressed ? Theme.borderStrong : Theme.surfaceRaised
                                radius: 6
                                border.color: Theme.border
                            }

                            onClicked: {
                                scheduleManager.copyToClipboard(control.currentTeacherInfo.email)
                                control.emailCopiedFeedback = true
                                emailCopiedTimer.restart()
                            }
                        }

                        Button {
                            id: tspMailBtn
                            Layout.preferredHeight: 26
                            Layout.preferredWidth: Math.max(66, tspMailLabel.implicitWidth + 14)
                            padding: 0
                            leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0

                            contentItem: Text {
                                id: tspMailLabel
                                text: i18n.t("write_email")
                                font.bold: true
                                font.pixelSize: Math.round(11 * control.uiScale)
                                color: Theme.onAccent
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            background: Rectangle {
                                color: tspMailBtn.pressed ? Theme.accentPressed : Theme.accent
                                radius: 6
                            }

                            onClicked: Qt.openUrlExternally("mailto:" + control.currentTeacherInfo.email)
                        }
                    }
                }
            }

            // Week parity toggle (non-session mode)
            RowLayout {
                visible: !scheduleManager.isTeacherSessionMode && !scheduleManager.isLoadingTeacherSchedule
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: i18n.t("week")
                    font.pixelSize: Math.round(12 * control.uiScale)
                    color: Theme.textSecondary
                }

                Repeater {
                    model: [
                        { val: "не чет", label: i18n.t("odd") },
                        { val: "чет", label: i18n.t("even") }
                    ]

                    Button {
                        id: parityBtn
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        Layout.minimumWidth: 0
                        Layout.preferredHeight: 32
                        padding: 0
                        readonly property bool active: scheduleManager.teacherWeekParity === modelData.val

                        contentItem: Text {
                            text: modelData.label
                            font.bold: parityBtn.active
                            font.pixelSize: Math.round(12 * control.uiScale)
                            color: parityBtn.active ? Theme.onAccent : Theme.textSecondary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        background: Rectangle {
                            color: parityBtn.active ? Theme.accent : (parityBtn.pressed ? Theme.borderStrong : Theme.inputColor)
                            radius: 8
                            border.color: parityBtn.active ? Theme.accent : Theme.border
                            border.width: 1
                        }

                        onClicked: scheduleManager.setTeacherWeekParity(modelData.val)
                    }
                }
            }

            // Day selector strip (non-session mode)
            RowLayout {
                visible: !scheduleManager.isTeacherSessionMode && !scheduleManager.isLoadingTeacherSchedule
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: 7

                    Button {
                        id: dayTabBtn
                        required property int index
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        padding: 0
                        leftPadding: 0
                        rightPadding: 0
                        topPadding: 0
                        bottomPadding: 0
                        leftInset: 0
                        rightInset: 0
                        topInset: 0
                        bottomInset: 0

                        readonly property bool isSelected: control.selectedDayIndex === index
                        readonly property bool hasLessons: {
                            var days = scheduleManager.teacherScheduleDays
                            return days && days.length > index && days[index].lessons && days[index].lessons.length > 0
                        }

                        contentItem: Item {
                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 2

                                Text {
                                    text: i18n.dayShort(dayTabBtn.index)
                                    font.bold: dayTabBtn.isSelected || dayTabBtn.hasLessons
                                    font.pixelSize: Math.round(11 * control.uiScale)
                                    color: dayTabBtn.isSelected
                                           ? Theme.onAccent
                                           : (dayTabBtn.hasLessons ? Theme.textPrimary : Theme.textTertiary)
                                    Layout.alignment: Qt.AlignHCenter
                                }

                                Rectangle {
                                    width: 4
                                    height: 4
                                    radius: 2
                                    Layout.alignment: Qt.AlignHCenter
                                    color: dayTabBtn.isSelected ? Theme.onAccent : Theme.accent
                                    visible: dayTabBtn.hasLessons
                                }
                            }
                        }

                        background: Rectangle {
                            color: dayTabBtn.isSelected
                                   ? Theme.accent
                                   : (dayTabBtn.pressed ? Theme.borderStrong : Theme.inputColor)
                            radius: 8
                            border.color: dayTabBtn.isSelected ? Theme.accent : Theme.border
                            border.width: 1
                        }

                        onClicked: control.selectedDayIndex = index
                    }
                }
            }

            // Loading schedule spinner
            ColumnLayout {
                visible: scheduleManager.isLoadingTeacherSchedule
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

            // Regular schedule list for selected day
            ListView {
                id: teacherDayListView
                visible: !scheduleManager.isLoadingTeacherSchedule
                         && !scheduleManager.isTeacherSessionMode
                         && control.currentDayLessons.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                model: control.currentDayLessons

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                delegate: LessonCard {
                    width: teacherDayListView.width
                    lessonData: modelData
                    uiScale: control.uiScale
                    isCompact: true
                    isViewingToday: control.selectedDayIndex === control.realTodayIndex
                                    && scheduleManager.teacherWeekParity === scheduleManager.calculateCurrentWeekParity()
                    currentTime: control.currentTime
                }
            }

            // Session schedule list
            ListView {
                id: teacherSessionListView
                visible: !scheduleManager.isLoadingTeacherSchedule
                         && scheduleManager.isTeacherSessionMode
                         && scheduleManager.teacherScheduleDays.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 14
                model: scheduleManager.teacherScheduleDays

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: teacherSessionDelegate
                    property var dayEntry: modelData
                    width: ListView.view ? ListView.view.width : 0
                    height: teacherSessionCol.implicitHeight
                    implicitHeight: teacherSessionCol.implicitHeight

                    ColumnLayout {
                        id: teacherSessionCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        spacing: 6

                        Text {
                            text: teacherSessionDelegate.dayEntry ? teacherSessionDelegate.dayEntry.dayName : ""
                            font.bold: true
                            font.pixelSize: Math.round(13 * control.uiScale)
                            color: teacherSessionDelegate.dayEntry && teacherSessionDelegate.dayEntry.isToday
                                   ? "#4ade80" : Theme.textPrimary
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }

                        Repeater {
                            model: teacherSessionDelegate.dayEntry ? teacherSessionDelegate.dayEntry.lessons : []

                            delegate: LessonCard {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                Layout.minimumWidth: 0
                                lessonData: modelData
                                uiScale: control.uiScale
                                isCompact: true
                                isViewingToday: teacherSessionDelegate.dayEntry ? teacherSessionDelegate.dayEntry.isToday : false
                                currentTime: control.currentTime
                            }
                        }
                    }
                }
            }

            // Empty state
            Rectangle {
                visible: !scheduleManager.isLoadingTeacherSchedule
                         && ((!scheduleManager.isTeacherSessionMode && control.currentDayLessons.length === 0)
                             || (scheduleManager.isTeacherSessionMode && scheduleManager.teacherScheduleDays.length === 0))
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Theme.inputColor
                radius: 10
                border.color: Theme.surfaceRaised
                border.width: 1

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 24
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: scheduleManager.teacherStatusMessage !== ""
                              ? scheduleManager.teacherStatusMessage
                              : i18n.t("no_lessons_day")
                        color: Theme.textSecondary
                        font.pixelSize: Math.round(13 * control.uiScale)
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
