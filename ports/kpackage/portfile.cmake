vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/kpackage
    REF "v${VERSION}"
    SHA512 0687f71ccdfa3b36f72e1473b6b832e425c692e7a727c129e665ed90ad87a6b7a0c32f8a1835025dc44599f708bc79f75f8b0f39f5e6792665e4555ee2807b55
    HEAD_REF master
    PATCHES
        remove-stale-static-install.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    INVERTED_FEATURES
        translations KF_SKIP_PO_PROCESSING
)

if(VCPKG_TARGET_IS_LINUX OR VCPKG_TARGET_IS_BSD)
    list(APPEND FEATURE_OPTIONS -DUSE_DBUS=ON)
else()
    list(APPEND FEATURE_OPTIONS -DUSE_DBUS=OFF)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_KF6DocTools=ON
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6package CONFIG_PATH lib/cmake/KF6Package)
vcpkg_copy_pdbs()
vcpkg_copy_tools(TOOL_NAMES kpackagetool6 AUTO_CLEAN)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
vcpkg_install_copyright(
    FILE_LIST ${LICENSE_FILES}
    COMMENT "src/kpackage/private/utils.h is licensed under LGPL-2.1-or-later, whose full text is not included in the upstream release. It can be obtained from https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt."
)
