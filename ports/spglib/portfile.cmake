set(PATCHES)
if(VCPKG_TARGET_IS_WINDOWS AND VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    list(APPEND PATCHES fix-static-header.patch)
endif()
if(NOT VCPKG_TARGET_IS_WINDOWS)
    list(APPEND PATCHES fix-pkgconfig.patch)
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO spglib/spglib
    REF "v${VERSION}"
    SHA512 663899958886131db06764b62c7a45ede80aacc2061f7f9fe90ee21c9c3a3cc495e28d863ad3f36c4832693c6f00878c36d8d3b407d7abaac2d4dbdcf337e6f2
    HEAD_REF develop
    PATCHES ${PATCHES}
)

string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "dynamic" SPGLIB_SHARED_LIBS)

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
    -DSPGLIB_WITH_TESTS=OFF
    -DSPGLIB_SHARED_LIBS=${SPGLIB_SHARED_LIBS}
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/Spglib)
vcpkg_fixup_pkgconfig()
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

# handle copyright
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
