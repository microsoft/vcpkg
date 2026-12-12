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

    # Some catalogs are under LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL,
    # whose texts LICENSES/ lacks
    vcpkg_download_distfile(LGPL_2_1_LICENSE
        URLS "https://raw.githubusercontent.com/KDE/kcoreaddons/v6.32.0/LICENSES/LGPL-2.1-only.txt"
        FILENAME "kuserfeedback-LGPL-2.1-only.txt"
        SHA512 4333d4f8f30fe7caf858a073b0896b39234cc04fab466019acb3ead0ee8a4832227df610632e9a25513b974cad9f7edcfd2089189495e5f9b8db68a2a9959691
    )
    vcpkg_download_distfile(LGPL_3_0_LICENSE
        URLS "https://raw.githubusercontent.com/KDE/kcoreaddons/v6.32.0/LICENSES/LGPL-3.0-only.txt"
        FILENAME "kuserfeedback-LGPL-3.0-only.txt"
        SHA512 e97fa67838ed7985197c77d2ebc470e02d2ebc5566dd190388a4dbd399962cf70dd43183d2e39381820c5e342ee7cebd4063a145f76f91b0935c73a49e57c72d
    )
    vcpkg_download_distfile(KDE_ACCEPTED_LGPL_LICENSE
        URLS "https://raw.githubusercontent.com/KDE/kcoreaddons/v6.32.0/LICENSES/LicenseRef-KDE-Accepted-LGPL.txt"
        FILENAME "kuserfeedback-LicenseRef-KDE-Accepted-LGPL.txt"
        SHA512 21d3e707d34089ab8d9b5f91e747dc8546c1bc398c71f0957b385469d6d9dc7d2d2f68013fae03829ad395a769668e9061eac88e02036b5959f3e4b762ed12d9
    )
    list(APPEND LICENSE_FILES "${LGPL_2_1_LICENSE}" "${LGPL_3_0_LICENSE}" "${KDE_ACCEPTED_LGPL_LICENSE}")
endif()
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
