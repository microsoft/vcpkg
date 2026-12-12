vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/modemmanager-qt
    REF "v${VERSION}"
    SHA512 9f04890b02727bcb3a2356a02f1decc79b5bf57db38c41ad9a49dbcf50291d5bffa01ae660b49e341e2ecdd12d39682322b98c377f635ffea57a3086f70b0eed
    HEAD_REF master
    PATCHES
        fix-static-library.patch
        fix-static-dependencies.patch
        exclude-test-only-target.patch
        fix-modemmanager-includes.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6modemmanagerqt CONFIG_PATH lib/cmake/KF6ModemManagerQt)
vcpkg_copy_pdbs()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
