vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO bobjen/spookyhash
    REF 91e49a0a93c5e4b561c3b52bb7c6e90cc2229696
    SHA512 9516cb0cf9c8f7d5ef5910a19dfba1ffbd8532c3c3137f7ba1353ae6c1fb43396c983bf4b5752cfde72187e916c52cff6e05869f912b6712b589f8b85f92ae6d
    HEAD_REF main
)

configure_file("${CURRENT_PORT_DIR}/CMakeLists.txt" "${SOURCE_PATH}/CMakeLists.txt" COPYONLY)
configure_file("${CURRENT_PORT_DIR}/unofficial-spookyhash-config.cmake.in" "${SOURCE_PATH}/unofficial-spookyhash-config.cmake.in" COPYONLY)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DSPOOKYHASH_VERSION=${VERSION}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME unofficial-spookyhash CONFIG_PATH lib/cmake/unofficial-spookyhash)
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(TOUCH "${CURRENT_PACKAGES_DIR}/share/${PORT}/usage-accurate")
