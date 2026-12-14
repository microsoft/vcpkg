vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/kholidays
    REF "v${VERSION}"
    SHA512 0fce532be081dc2a241b36d42f865fc1a5be2702ffc2cd21c6f618d581bfffa7073582fff2bc138c2f3b00e658061cdac85a04b2ef8bfbfab080f0299507d54d
    HEAD_REF master
    PATCHES
        optional-qml.patch
        generate-flexlexer-header.patch
        detect-flex-types.patch
        export-qml-modules.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        qml          CMAKE_REQUIRE_FIND_PACKAGE_Qt6Qml
    INVERTED_FEATURES
        qml          CMAKE_DISABLE_FIND_PACKAGE_Qt6Qml
        translations KF_SKIP_PO_PROCESSING
)

vcpkg_find_acquire_program(FLEX)
vcpkg_find_acquire_program(BISON)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        -DKDE_INSTALL_QMLDIR=Qt6/qml
        "-DFLEX_EXECUTABLE=${FLEX}"
        "-DBISON_EXECUTABLE=${BISON}"
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6holidays CONFIG_PATH lib/cmake/KF6Holidays)

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static" AND "qml" IN_LIST FEATURES AND NOT VCPKG_BUILD_TYPE)
    # The static QML module objects are installed in the QML directory, debug/Qt6/qml for the debug build
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/share/kf6holidays/KF6HolidaysTargets-debug.cmake"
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
list(APPEND LICENSE_FILES
    "${SOURCE_PATH}/src/sunevents.h"
    "${SOURCE_PATH}/src/hebrewconverter.h"
)
vcpkg_install_copyright(
    FILE_LIST ${LICENSE_FILES}
    COMMENT "SunEvents (src/sunevents.h) is licensed under (LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL), the Hebrew calendar converter (src/hebrewconverter.h) is licensed under GPL-2.0-or-later, and the week number routine in src/parsers/qcalendarsystem.cpp is licensed under BSD-3-Clause. Their full license texts are not included in the upstream release and can be obtained from https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt, https://www.gnu.org/licenses/lgpl-3.0.txt, https://invent.kde.org/frameworks/kcoreaddons/-/raw/master/LICENSES/LicenseRef-KDE-Accepted-LGPL.txt, https://www.gnu.org/licenses/old-licenses/gpl-2.0.txt, and https://spdx.org/licenses/BSD-3-Clause.html."
)
