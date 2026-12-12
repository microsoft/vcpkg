vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/kuserfeedback
    REF "v${VERSION}"
    SHA512 a74c477f4d17b10743e880eed01d1bac03a9633172c0b5ee06063423ea8cc433471bc9cd7bdf9b6bddce3183f028cadaf5cc4d3628f823c01a746dbdbed1a68b
    HEAD_REF master
    PATCHES
        export-qml-modules.patch
        fix-qt-gui-dependency.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        qml          CMAKE_REQUIRE_FIND_PACKAGE_Qt6Qml
        widgets      CMAKE_REQUIRE_FIND_PACKAGE_Qt6Widgets
    INVERTED_FEATURES
        qml          CMAKE_DISABLE_FIND_PACKAGE_Qt6Qml
        widgets      CMAKE_DISABLE_FIND_PACKAGE_Qt6Widgets
        translations KF_SKIP_PO_PROCESSING
)

vcpkg_find_acquire_program(FLEX)
vcpkg_find_acquire_program(BISON)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DENABLE_CONSOLE=OFF
        -DENABLE_DOCS=OFF
        -DENABLE_PHP=OFF
        -DENABLE_PHP_UNIT=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_QmlLint=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Charts=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6PrintSupport=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Test=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        -DKDE_INSTALL_QMLDIR=Qt6/qml
        "-DFLEX_EXECUTABLE=${FLEX}"
        "-DBISON_EXECUTABLE=${BISON}"
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6userfeedback CONFIG_PATH lib/cmake/KF6UserFeedback)

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static" AND "qml" IN_LIST FEATURES AND NOT VCPKG_BUILD_TYPE)
    # The static QML module objects are installed in the QML directory, debug/Qt6/qml for the debug build
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/share/kf6userfeedback/KF6UserFeedbackTarget-debug.cmake"
        [[${_IMPORT_PREFIX}/Qt6/qml/]]
        [[${_IMPORT_PREFIX}/debug/Qt6/qml/]]
    )
endif()

vcpkg_copy_pdbs()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
set(COPYRIGHT_OPTIONS "")
if("translations" IN_LIST FEATURES)
    # The translation catalogs state their copyright notices and licenses in their header comments
    file(GLOB_RECURSE catalogs RELATIVE "${SOURCE_PATH}" "${SOURCE_PATH}/poqm/*.po")
    set(notices "")
    foreach(catalog IN LISTS catalogs)
        file(STRINGS "${SOURCE_PATH}/${catalog}" header REGEX "^# " ENCODING UTF-8 LIMIT_INPUT 1024)
        if(header)
            list(JOIN header "\n" header)
            string(APPEND notices "${catalog}:\n${header}\n\n")
        endif()
    endforeach()
    file(WRITE "${CURRENT_BUILDTREES_DIR}/translation-notices.txt" "${notices}")
    list(APPEND LICENSE_FILES "${CURRENT_BUILDTREES_DIR}/translation-notices.txt")

    set(COPYRIGHT_OPTIONS
        COMMENT "Some translation catalogs (ca, ca@valencia, uk) are licensed under (LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL), whose full license texts are not included in the upstream release. They can be obtained from https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt, https://www.gnu.org/licenses/lgpl-3.0.txt, and https://invent.kde.org/frameworks/kcoreaddons/-/raw/master/LICENSES/LicenseRef-KDE-Accepted-LGPL.txt."
    )
endif()
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES} ${COPYRIGHT_OPTIONS})
