vcpkg_download_distfile(ARCHIVE
    URLS "https://www.qcustomplot.com/release/${VERSION}/QCustomPlot.tar.gz"
    FILENAME "QCustomPlot-${VERSION}.tar.gz"
    SHA512 6a97c40073b74b0db75e47e75e3b1e21c3322c3e5a8ba8551951e79ba8401a290264ea9624f7f6e0743a1d2589eb67e38f97e74d4e33dea239fe27f8246f2e54
)
vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
)

vcpkg_download_distfile(ARCHIVE
    URLS "https://www.qcustomplot.com/release/${VERSION}/QCustomPlot-sharedlib.tar.gz"
    FILENAME "QCustomPlot-sharedlib-${VERSION}.tar.gz"
    SHA512 ae57c4d7d7dbef87ef22c96e5be4d0175765856dee3188537a332440da1c4ecb709cec4c0669e70bfcd3d8aff53c5f8c9cf971246a19df2f733c7326a6492ad1
)
vcpkg_extract_source_archive(
    SharedLib_SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    PATCHES
        config.patch
)
file(RENAME "${SharedLib_SOURCE_PATH}" "${SOURCE_PATH}/qcustomplot-sharedlib")

vcpkg_qmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/qcustomplot-sharedlib/sharedlib-compilation/sharedlib-compilation.pro"
    QMAKE_OPTIONS
        "${OSX_OPTIONS}"
)
vcpkg_qmake_install()

vcpkg_copy_pdbs()

# Upstream does not provide a CMake config
configure_file("${CMAKE_CURRENT_LIST_DIR}/unofficial-qcustomplot-config.cmake.in"
    "${CURRENT_PACKAGES_DIR}/share/unofficial-qcustomplot/unofficial-qcustomplot-config.cmake" @ONLY)

include(CMakePackageConfigHelpers)
write_basic_package_version_file("${CURRENT_PACKAGES_DIR}/share/unofficial-qcustomplot/unofficial-qcustomplot-config-version.cmake"
    VERSION "${VERSION}"
    COMPATIBILITY SameMajorVersion
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/GPL.txt")
