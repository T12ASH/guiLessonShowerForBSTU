cmake_minimum_required(VERSION 3.16)

project(BSTUcurriculum VERSION 1.1.5 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 QuickDialogs2 Network Svg)

qt_standard_project_setup(REQUIRES 6.8)

qt_add_executable(appBSTUcurriculum
    src/main.cpp
)

target_include_directories(appBSTUcurriculum PRIVATE src updater)
target_compile_definitions(appBSTUcurriculum PRIVATE APP_VERSION="${PROJECT_VERSION}")

qt_add_qml_module(appBSTUcurriculum
    URI BSTUcurriculum
    VERSION 1.1.5
    QML_FILES
        Main.qml
        Translations.js
        components/GroupPickerPopup.qml
        components/PeriodPickerPopup.qml
        components/SettingsDialog.qml
        components/UpdateDialog.qml
        components/UpdateAskDialog.qml
        components/LessonCard.qml
        components/DaySelectorBar.qml
        components/AppBackground.qml
        components/ThemeSlider.qml
        components/HueSlider.qml
        views/SetupScreen.qml
        views/ScheduleView.qml
        components/ScaleConfirmPopup.qml
    RESOURCES
        icons/app.svg
        icons/settings.svg
        icons/palette.svg
        icons/image.svg
        icons/close.svg
        icons/check.svg
        icons/arrow_down.svg
        icons/chevron_left.svg
        icons/chevron_right.svg
        icons/play_circle.svg
        icons/hourglass.svg
        icons/dash.svg
        icons/telegram.svg
        icons/github.svg
        icons/codeberg.svg
        icons/switchLang.svg
        icons/updater.svg
        updater/update_info.json
    SOURCES
        src/schedulemanager.h
        src/schedulemanager.cpp
        src/thememanager.h
        src/thememanager.cpp
        updater/updater.hpp
        updater/updater.cpp
)

target_link_libraries(appBSTUcurriculum
    PRIVATE
        Qt6::Quick
        Qt6::QuickControls2
        Qt6::QuickDialogs2
        Qt6::Network
        Qt6::Svg
)
include(GNUInstallDirs)
install(TARGETS appBSTUcurriculum RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
if (ANDROID)
    include(FetchContent)
    FetchContent_Declare(
        android_openssl
        DOWNLOAD_EXTRACT_TIMESTAMP true
        URL https://github.com/KDAB/android_openssl/archive/refs/heads/master.zip
    )
    FetchContent_MakeAvailable(android_openssl)
    include(${android_openssl_SOURCE_DIR}/android_openssl.cmake)

    set_target_properties(appBSTUcurriculum PROPERTIES
        QT_ANDROID_PACKAGE_NAME "org.bstu.schedule"
        QT_ANDROID_APP_NAME "Расписание БГТУ"
        QT_ANDROID_TARGET_SDK_VERSION 34
        QT_ANDROID_MIN_SDK_VERSION 26
        QT_ANDROID_PERMISSIONS "android.permission.INTERNET" "android.permission.ACCESS_NETWORK_STATE" "android.permission.REQUEST_INSTALL_PACKAGES"
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
    )

    add_android_openssl_libraries(appBSTUcurriculum)
endif()