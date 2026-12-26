vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO joelbenway/lob
    REF "v${VERSION}"
    SHA512 1162ea81a186ecbe3db0a500c9d6a45c6275ee093022b0d657f594b8b75f5c0986df0be26caa3a2ef76fb54096e49badee2d2b708bd734b9f36d318dfb329dfd
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DLOB_DEVELOPER_MODE=OFF
        -DLOB_PYTHON=OFF
        -DBUILD_EXAMPLES=OFF
        -DBUILD_BENCHMARKS=OFF
        -DBUILD_TOOLS=OFF
        -DCMAKE_INSTALL_INCLUDEDIR=include
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/lob)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
