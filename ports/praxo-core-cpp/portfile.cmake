vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_download_distfile(ARCHIVE
    URLS "https://api.github.com/repos/axisvela/praxo-core/tarball/b5987c3c3715b96747dd7a34a502084be04c390f"
    FILENAME "praxo-core-b5987c3c3715.tar.gz"
    SHA512 ae38790dddb1829c24b5f39c3a975f23d87178305976d15c5b9ca9aa1def8d00eb5ffca8a7b31f250bed7a55c1e083c7b700e9e7827eb1efd2860412e7ef0e67
)
vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/language/cpp"
    OPTIONS
        -DBUILD_TESTING=OFF
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME praxo-cpp
    CONFIG_PATH lib/cmake/praxo-cpp
)
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")

