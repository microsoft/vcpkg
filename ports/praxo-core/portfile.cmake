vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO axisvela/praxo-core
    REF 312d1902e84ef9958f4ffb59b64ddbd3d1b3c1f5 # c/v0.18.0
    SHA512 c1f9df8f95cdfeac71b505ca4ab711e7c8df7e252b6080935779d22fb921a6a483fb1d86521a569716fbd476037a905bf5ec46aa6d884975bfe97d02e33ecb09
    USE_TARBALL_API
    PATCHES export-threads.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/language/c"
    OPTIONS
        -DBUILD_TESTING=OFF
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME praxo-core
    CONFIG_PATH lib/cmake/praxo-core
)
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
