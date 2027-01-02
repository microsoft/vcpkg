vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO aidansowa/deskline-cpp
    REF "v${VERSION}"
    SHA512 2930144616b4e2b1c87ba68809214dd2afe640da783066a7c7e7c027c2013a2209c56b7763639cb7ee97354e7eb39d66b5d3b63fcd9c27b6c77f78734280991a
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DDESKLINE_BUILD_TESTS=OFF
        -DDESKLINE_BUILD_EXAMPLES=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME deskline
    CONFIG_PATH lib/cmake/deskline
)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug"
    "${CURRENT_PACKAGES_DIR}/lib"
)
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage"
    DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
