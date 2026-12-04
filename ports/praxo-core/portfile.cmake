vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_download_distfile(ARCHIVE
    URLS "https://api.github.com/repos/axisvela/praxo-core/tarball/5f94e5d095ad15f760c1b45210f327c3e8070eeb"
    FILENAME "praxo-core-5f94e5d095ad.tar.gz"
    SHA512 136112610378774e3821a0be183c3a817b1a65bda44ebc16cbb2ca451ad52210b4621b4170423a88c4c7f675a2b47a4693246a2462257e49b42aebc142da9cd2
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

