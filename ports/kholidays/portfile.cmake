vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/kholidays
    REF "v${VERSION}"
    SHA512 0fce532be081dc2a241b36d42f865fc1a5be2702ffc2cd21c6f618d581bfffa7073582fff2bc138c2f3b00e658061cdac85a04b2ef8bfbfab080f0299507d54d
    HEAD_REF master
    PATCHES
        optional-qml.patch
        kholidays-6.32.0-flex_fixes-1.patch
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

if(CMAKE_HOST_WIN32)
    cmake_path(GET FLEX PARENT_PATH flex_include_dir)
    list(APPEND FEATURE_OPTIONS "-DFLEX_INCLUDE_DIR:PATH=${flex_include_dir}")
endif()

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
# LICENSES/ lacks the texts of the licenses of SunEvents, of the Hebrew calendar converter,
# and of the week number routine in qcalendarsystem.cpp
vcpkg_download_distfile(GPL_2_0_LICENSE
    URLS "https://www.gnu.org/licenses/old-licenses/gpl-2.0.txt"
    FILENAME "kholidays-GPL-2.0.txt"
    SHA512 7a1dba2c878f7a2395175da465a20103ac7e33b145c662373114cd84a29b2b1f0a45e04e6140cdcdf56c11e2e0260dab90a2cc29babc0e6cbf1676b1dd377af2
)
vcpkg_download_distfile(LGPL_2_1_LICENSE
    URLS "https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt"
    FILENAME "kholidays-LGPL-2.1.txt"
    SHA512 e7e968ad0983d03f6bea8b35de580ce6d717fd4ade95e32ed26807d8ae89631c0f188a7a18f9eefba9a2eba46c31aa8b1f2aaa56621dea1df5140919b441ba39
)
vcpkg_download_distfile(LGPL_3_0_LICENSE
    URLS "https://www.gnu.org/licenses/lgpl-3.0.txt"
    FILENAME "kholidays-LGPL-3.0.txt"
    SHA512 6a21e9f6706dacb99162dd4c70ec704e3fdf283b93ca2cc1521e08e55e0727db4c7384d027d54739f100cd26c8d3d5be717715c6b21086a9bb22efb893c34fcf
)
vcpkg_download_distfile(KDE_ACCEPTED_LGPL_LICENSE
    URLS "https://raw.githubusercontent.com/KDE/kcoreaddons/v6.31.0/LICENSES/LicenseRef-KDE-Accepted-LGPL.txt"
    FILENAME "kholidays-LicenseRef-KDE-Accepted-LGPL.txt"
    SHA512 21d3e707d34089ab8d9b5f91e747dc8546c1bc398c71f0957b385469d6d9dc7d2d2f68013fae03829ad395a769668e9061eac88e02036b5959f3e4b762ed12d9
)
vcpkg_download_distfile(BSD_3_CLAUSE_LICENSE
    URLS "https://raw.githubusercontent.com/KDE/kcoreaddons/v6.31.0/LICENSES/BSD-3-Clause.txt"
    FILENAME "kholidays-BSD-3-Clause.txt"
    SHA512 a4a301dc9c6af57586e26a112fa3cf449b147b1dd8d6879b6042efbe2e8a985fed635ce43734fbad2f6bbf570c4677cf7eeb4abea4ff361c15c0dfc371bad426
)
list(APPEND LICENSE_FILES
    "${SOURCE_PATH}/src/sunevents.h"
    "${SOURCE_PATH}/src/hebrewconverter.h"
    "${GPL_2_0_LICENSE}"
    "${LGPL_2_1_LICENSE}"
    "${LGPL_3_0_LICENSE}"
    "${KDE_ACCEPTED_LGPL_LICENSE}"
    "${BSD_3_CLAUSE_LICENSE}"
)
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
