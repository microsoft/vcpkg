if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_STATIC_LIBRARY)
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO machframework/mach
    REF "v${VERSION}"
    SHA512 5c46a78169d6a2c18ebcc189981d0ad96c72a2a721a8e44e482166eda23de57e31e586ee9fea54796c5c0bf9468f00b014b8e984c20eb031a1e17cc6a227a529
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DMACH_BUILD_TESTS=OFF
        -DMACH_BUILD_BENCHMARKS=OFF
        -DMACH_BUILD_EXAMPLES=OFF
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(
    CONFIG_PATH lib/cmake/Mach
)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
        "${CURRENT_PORT_DIR}/LICENSE-BSL-1.0.txt"
)
