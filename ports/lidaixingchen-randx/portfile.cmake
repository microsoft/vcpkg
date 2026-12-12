set(VCPKG_BUILD_TYPE release)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO lidaixingchen/RandX
    REF v${VERSION}
    SHA512 16cfd286a174e8d6fdd46112c36a909b013464a60787593fbff1aa12df73d354e2fd0a6e7a04ed3c9ec4ab719160cfa7d28d4fd5ba65fdf364648b512441dac1
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DRANDX_BUILD_TESTS=OFF
        -DRANDX_BUILD_BENCHMARK=OFF
        -DRANDX_BUILD_EXAMPLES=OFF
        -DRANDX_ENABLE_HEADER_TOOLS=OFF
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME RandX CONFIG_PATH lib/cmake/RandX)
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
