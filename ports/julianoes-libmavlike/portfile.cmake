vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO julianoes/libmavlike
    REF 1fa194035bf309ddeba3e12890d1c161c790a0b1
    SHA512 8a638775caeaf18ec826d05c673a84ee5108cf73beb9164967e0a5955b1088449c93c609adf8f8b0d003460fd37d6a7a351b4428e4b6c506c49e2ba98b6b842a
    HEAD_REF mavsdk-fork
    PATCHES
        fix-config-dependencies.patch
        use-picosha2-header.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME mav CONFIG_PATH share/mav/cmake)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
