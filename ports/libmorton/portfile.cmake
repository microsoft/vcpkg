vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Forceflow/libmorton
    REF "v${VERSION}"
    SHA512 3bc377216f36bb523820dd982b716055bfaeac0d1199b133b428b58a2f852ef46942659d139e9b98a2fca7df3b5143dabdba4f0a479b2601f19b6acbfb98aecc
    HEAD_REF main
    PATCHES
        fix-project-version.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(CONFIG_PATH share/cmake/libmorton)
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
