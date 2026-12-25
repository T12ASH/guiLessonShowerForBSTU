cmake_minimum_required(VERSION 3.16)

project(BSTUcurriculum VERSION 1.4.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 QuickDialogs2 Network Svg)

qt_standard_project_setup(REQUIRES 6.8)

# --- Kotlin/Native Teacher API library (auto-built by CMake via Gradle) ---
if (ANDROID)
    if (CMAKE_ANDROID_ARCH_ABI STREQUAL "arm64-v8a")
        set(_KN_TARGET "androidNativeArm64")
        set(_KN_TASK "linkReleaseSharedAndroidNativeArm64")
    elseif (CMAKE_ANDROID_ARCH_ABI STREQUAL "x86_64")
        set(_KN_TARGET "androidNativeX64")
        set(_KN_TASK "linkReleaseSharedAndroidNativeX64")
    else()
        set(_KN_TARGET "androidNativeArm64")
        set(_KN_TASK "linkReleaseSharedAndroidNativeArm64")
    endif()
    set(_KN_LIB_FILENAME "libteacher_api.so")
elseif (WIN32)
    set(_KN_TARGET "mingwX64")
    set(_KN_TASK "linkReleaseSharedMingwX64")
    set(_KN_LIB_FILENAME "teacher_api.dll")
elseif (APPLE)
    if (CMAKE_SYSTEM_PROCESSOR MATCHES "arm64|aarch64")
        set(_KN_TARGET "macosArm64")
        set(_KN_TASK "linkReleaseSharedMacosArm64")
    else()
        set(_KN_TARGET "macosX64")
        set(_KN_TASK "linkReleaseSharedMacosX64")
    endif()
    set(_KN_LIB_FILENAME "libteacher_api.dylib")
else()
    set(_KN_TARGET "linuxX64")
    set(_KN_TASK "linkReleaseSharedLinuxX64")
    set(_KN_LIB_FILENAME "libteacher_api.so")
endif()

set(KOTLIN_SRC_DIR "${CMAKE_CURRENT_SOURCE_DIR}/kotlin_src")
set(TEACHER_API_LIB_DIR
    "${KOTLIN_SRC_DIR}/build/bin/${_KN_TARGET}/releaseShared"
    CACHE PATH "Directory containing compiled Kotlin/Native libteacher_api"
)
set(_TEACHER_API_LIB "${TEACHER_API_LIB_DIR}/${_KN_LIB_FILENAME}")

option(AUTO_BUILD_TEACHER_API "Automatically build Kotlin/Native teacher_api via Gradle during CMake build" ON)

if (AUTO_BUILD_TEACHER_API)
    if (WIN32 AND EXISTS "${KOTLIN_SRC_DIR}/gradlew.bat")
        set(GRADLE_EXECUTABLE "${KOTLIN_SRC_DIR}/gradlew.bat")
    elseif (NOT WIN32 AND EXISTS "${KOTLIN_SRC_DIR}/gradlew")
        set(GRADLE_EXECUTABLE "${KOTLIN_SRC_DIR}/gradlew")
    else()
        find_program(GRADLE_EXECUTABLE NAMES gradle gradle.bat)
    endif()

    if (NOT GRADLE_EXECUTABLE)
        message(FATAL_ERROR
            "Gradle not found. Install Gradle (or add gradlew in kotlin_src/) "
            "or pass -DAUTO_BUILD_TEACHER_API=OFF -DTEACHER_API_LIB_DIR=/path/to/lib."
        )
    endif()

    file(GLOB_RECURSE _KOTLIN_API_SOURCES
        "${KOTLIN_SRC_DIR}/src/*.kt"
        "${KOTLIN_SRC_DIR}/build.gradle.kts"
        "${KOTLIN_SRC_DIR}/settings.gradle.kts"
    )

    add_custom_command(
        OUTPUT "${_TEACHER_API_LIB}"
        COMMAND "${GRADLE_EXECUTABLE}" "${_KN_TASK}"
        WORKING_DIRECTORY "${KOTLIN_SRC_DIR}"
        DEPENDS ${_KOTLIN_API_SOURCES}
        COMMENT "Building Kotlin/Native library (${_KN_TASK})..."
        VERBATIM
    )

    add_custom_target(build_teacher_api DEPENDS "${_TEACHER_API_LIB}")
else()
    if (NOT EXISTS "${_TEACHER_API_LIB}")
        message(FATAL_ERROR
            "Kotlin/Native library not found: ${_TEACHER_API_LIB}. "
            "Enable -DAUTO_BUILD_TEACHER_API=ON or build it with: cd kotlin_src && gradle ${_KN_TASK}"
        )
    endif()
endif()

add_library(teacher_api_imported SHARED IMPORTED GLOBAL)
set_target_properties(teacher_api_imported PROPERTIES
    IMPORTED_LOCATION "${_TEACHER_API_LIB}"
)
if (WIN32)
    set_target_properties(teacher_api_imported PROPERTIES
        IMPORTED_IMPLIB "${_TEACHER_API_LIB}"
    )
endif()
if (TARGET build_teacher_api)
    add_dependencies(teacher_api_imported build_teacher_api)
endif()

qt_add_executable(appBSTUcurriculum
    src/main.cpp
)

if (TARGET build_teacher_api)
    add_dependencies(appBSTUcurriculum build_teacher_api)
endif()

target_include_directories(appBSTUcurriculum PRIVATE
    src
    updater
    "${KOTLIN_SRC_DIR}/include"
)
target_compile_definitions(appBSTUcurriculum PRIVATE APP_VERSION="${PROJECT_VERSION}")

qt_add_qml_module(appBSTUcurriculum
    URI BSTUcurriculum
    VERSION 1.4.0
    QML_FILES
        Main.qml
        Translations.js
        components/GroupPickerPopup.qml
        components/PeriodPickerPopup.qml
        components/TeacherSearchPopup.qml
        components/UsefulLinksPopup.qml
        components/SettingsDialog.qml
        components/AdvancedSettingsDialog.qml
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
        icons/dark.svg
        icons/light.svg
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
        teacher_api_imported
)

if (WIN32)
    add_custom_command(TARGET appBSTUcurriculum POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${_TEACHER_API_LIB}"
            "$<TARGET_FILE_DIR:appBSTUcurriculum>"
    )
elseif (NOT ANDROID)
    set_target_properties(appBSTUcurriculum PROPERTIES
        BUILD_RPATH "${TEACHER_API_LIB_DIR}"
        INSTALL_RPATH "$ORIGIN"
    )
endif()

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
        QT_ANDROID_EXTRA_LIBS "${_TEACHER_API_LIB}"
    )

    add_android_openssl_libraries(appBSTUcurriculum)
endif()