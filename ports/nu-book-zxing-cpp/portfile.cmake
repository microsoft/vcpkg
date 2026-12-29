vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO zxing-cpp/zxing-cpp
    REF "v${VERSION}"
    SHA512 e13230c8aa2bdc76c2be5a0a79f3c27bfbdc947023d42421b40f6c6159287f06f558c3999d5be01bc9654b0e971f108967242fbc4c84fd33c23020a929a08ff0
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DZXING_EXAMPLES=OFF
        -DZXING_WRITERS=OLD
        -DZXING_C_API=OFF
)

vcpkg_cmake_install()
vcpkg_fixup_pkgconfig()

vcpkg_cmake_config_fixup(
    CONFIG_PATH lib/cmake/ZXing
    PACKAGE_NAME ZXing
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(
    COMMENT "Upstream does not provide a standalone BSD-3-Clause license for libzueci. zueci.c also contains the LicenseRef-Hoehrmann-UTF-8 notice."
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
        "${SOURCE_PATH}/core/src/libzueci/zueci.c"
        "${SOURCE_PATH}/core/src/libzueci/zueci_sb.h"
)
