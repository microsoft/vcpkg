vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO zxing-cpp/zxing-cpp
    REF "v${VERSION}"
    SHA512 915d68efd53f15985ac7b0412abd26f5400b07043c95611d0a6503093a829e40810d70de6dc511f9feca2d5a5fbfc47a2bbf0f92453d09571fc4c9cd506e7b2b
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
