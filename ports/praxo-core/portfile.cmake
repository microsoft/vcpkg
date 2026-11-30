vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO axisvela/praxo-core
    REF e30af3a2e0b36805997b3eb7120d7d7793ffa9af
    SHA512 33ef9d89bb45751fc39862704a3de46b65b25b7cc52b184d3623eb79ed74d0bdf0356c4bab918238fd2a5de7b350061971558503bc57677e8599c593e936544a
    HEAD_REF main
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

