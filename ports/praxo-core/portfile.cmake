vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_download_distfile(ARCHIVE
    URLS "https://api.github.com/repos/axisvela/praxo-core/tarball/e30af3a2e0b36805997b3eb7120d7d7793ffa9af"
    FILENAME "praxo-core-e30af3a2e0b3.tar.gz"
    SHA512 33ef9d89bb45751fc39862704a3de46b65b25b7cc52b184d3623eb79ed74d0bdf0356c4bab918238fd2a5de7b350061971558503bc57677e8599c593e936544a
)
vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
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

