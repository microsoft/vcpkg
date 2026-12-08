vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO rioki/glow
    REF "v${VERSION}"
    SHA512 34609b77f11f6bc2b19ea62a0e4ca877c0cf2a013c8627c6d4a045d6e14a5df6250e6ea8f299488d08ac3cb59e5b9fd879ccc82309119055739424c342cd1216
    PATCHES
        fix-cmake.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME "rioki_glow")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

file(INSTALL "${SOURCE_PATH}/LICENSE.txt" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}" RENAME copyright)
