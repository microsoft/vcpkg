vcpkg_download_distfile(ARCHIVE
    URLS "https://github.com/TA-Lib/ta-lib/releases/download/v${VERSION}/ta-lib-${VERSION}-src.tar.gz"
    FILENAME "ta-lib-${VERSION}-src.tar.gz"
    SHA512 5a20d23c41f931ca638708535d3898edeb83be0115ff6adcf97cc01cee68ce686ea81dfa768af5a67cd790d111e2bebb1f3c24e2be2e2c14acaa2ec3bb7b0a8a
)
vcpkg_extract_source_archive(SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
)

string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "static" TALIB_BUILD_STATIC)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DBUILD_STATIC_LIBS=${TALIB_BUILD_STATIC}
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME ta-lib CONFIG_PATH lib/cmake/ta-lib)
vcpkg_copy_pdbs()
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

file(INSTALL
    "${CMAKE_CURRENT_LIST_DIR}/vcpkg-cmake-wrapper.cmake"
    DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}"
)
file(TOUCH "${CURRENT_PACKAGES_DIR}/share/${PORT}/usage-accurate")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
