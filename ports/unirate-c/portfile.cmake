vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO UniRate-API/unirate-c
    REF "v${VERSION}"
    SHA512 e5494279d256984667a55a9a44a098a8710cc7be23c249c218bbc16e84a2b69a18970ce4bc0e79a199305ff240661f5f235416ae6b7e5168dcb4016b09843415
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME unirate CONFIG_PATH share/unirate)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
