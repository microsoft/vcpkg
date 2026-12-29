vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_download_distfile(ARCHIVE
    URLS "https://github.com/krpc/krpc/releases/download/v${VERSION}/krpc-cpp-${VERSION}.zip"
    FILENAME "krpc-cpp-${VERSION}.zip"
    SHA512 d839c7489195d31244787e72dfe791d9821791b0d14913ad8f3b7cfb3d69eea4d66c299031579630232a37e99a18739a1a12abce8c58bf07c85e45f0e2b2bae8
)

vcpkg_extract_source_archive(SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    SOURCE_BASE "krpc-cpp-${VERSION}"
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DKRPC_FETCH_PROTOBUF=OFF
        -DKRPC_FETCH_ASIO=OFF
        -DKRPC_FETCH_ABSL=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/krpc)
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")
vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE"
)
