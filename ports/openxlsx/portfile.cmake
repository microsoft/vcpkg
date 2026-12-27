vcpkg_download_distfile(ARCHIVE
    URLS "https://codeberg.org/lars_uffmann/OpenXLSX/archive/v${VERSION}.tar.gz"
    FILENAME "v${VERSION}.tar.gz"
    SHA512 707032394c5403d1f30c693875565a264d12bf22af89c865c1b209d7c07b3e746fe54a5b98992c08d9f7e742b000a1ae419ef8d46d384d40c3e60edf5e7b6220
)

vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    SOURCE_BASE "${VERSION}"
    PATCHES
        fix-build-system.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DOPENXLSX_CREATE_DOCS=OFF
        -DOPENXLSX_BUILD_BENCHMARKS:BOOL=OFF
        -DOPENXLSX_BUILD_SAMPLES:BOOL=OFF
        -DOPENXLSX_BUILD_TESTS:BOOL=OFF
        -DOPENXLSX_COMPACT_MODE:BOOL=OFF
        -DOPENXLSX_CREATE_DOCS:BOOL=OFF
        -DOPENXLSX_NOWIDE_STANDALONE:BOOL=OFF
        -DOPENXLSX_LOCAL_PACKAGES_ONLY:BOOL=ON
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(CONFIG_PATH "lib/cmake/OpenXLSX")
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
