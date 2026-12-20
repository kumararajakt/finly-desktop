cmake_minimum_required(VERSION 3.20)

project(finly VERSION 0.4.0 LANGUAGES CXX)

option(USE_KIRIGAMI "Build with KDE Frameworks & Kirigami UI (OFF = pure Qt QML)" OFF)
option(BUILD_ANDROID "Enable Android build" OFF)

if(ANDROID AND NOT BUILD_ANDROID)
    message(STATUS "Android build is disabled for now (pass -DBUILD_ANDROID=ON to enable).")
    return()
endif()

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

set(QT_MIN_VERSION "6.6.0")
set(KF_MIN_VERSION "6.0.0")

if(USE_KIRIGAMI)
    find_package(ECM ${KF_MIN_VERSION} REQUIRED NO_MODULE)
    set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

    include(KDEInstallDirs)
    include(KDECMakeSettings)
    include(KDECompilerSettings NO_POLICY_SCOPE)
    include(ECMInstallIcons)
    if(ANDROID)
        include(ECMAddAndroidApk)
    endif()
else()
    include(GNUInstallDirs)
    set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
    set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")
    set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")
    find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS Core)
    qt_standard_project_setup(REQUIRES ${QT_MIN_VERSION})
endif()

include(FeatureSummary)

find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS
    Core
    Quick
    Qml
    QuickControls2
    Sql
    Network
)

if(NOT ANDROID)
    find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS Widgets)
    find_package(PkgConfig QUIET)
    if(PkgConfig_FOUND)
        pkg_check_modules(LIBSECRET QUIET IMPORTED_TARGET libsecret-1)
    endif()
endif()

qt_policy(SET QTP0001 NEW)

if(USE_KIRIGAMI)
    find_package(KF6 ${KF_MIN_VERSION} REQUIRED COMPONENTS
        Kirigami
        I18n
        CoreAddons
        Config
        Notifications
    )

    if(NOT ANDROID)
        find_package(KF6 ${KF_MIN_VERSION} REQUIRED COMPONENTS QQC2DesktopStyle)
    endif()
endif()

add_subdirectory(src)

include(CTest)
if(BUILD_TESTING)
    add_subdirectory(tests)
endif()

if(NOT ANDROID)
    if(USE_KIRIGAMI)
        install(PROGRAMS com.kumar.finly.desktop DESTINATION ${KDE_INSTALL_APPDIR})
        install(FILES com.kumar.finly.metainfo.xml DESTINATION ${KDE_INSTALL_METAINFODIR})
        install(FILES com.kumar.finly.svg DESTINATION ${KDE_INSTALL_ICONDIR}/hicolor/scalable/apps)
    else()
        install(PROGRAMS com.kumar.finly.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
        install(FILES com.kumar.finly.metainfo.xml DESTINATION ${CMAKE_INSTALL_DATADIR}/metainfo)
        install(FILES com.kumar.finly.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps)
    endif()
endif()

feature_summary(WHAT ALL INCLUDE_QUIET_PACKAGES FATAL_ON_MISSING_REQUIRED_PACKAGES)
