vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO aklomp/base64
    REF "v${VERSION}"
    SHA512 9dace229244b86b2fba4441f447167aa405a18bc58d43ef0c3256d442bae05311ff4db52f047a2fdee3c89d7ee6f77cfbb911b5fbefe82e56607ee97c806677f
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBASE64_BUILD_CLI=OFF
        -DBASE64_REGENERATE_TABLES=OFF
        -DBASE64_WERROR=OFF
        -DBASE64_WITH_OpenMP=OFF
)

vcpkg_cmake_install()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/libbase64.h" "#if defined(BASE64_STATIC_DEFINE)" "#if 1")
else()
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/libbase64.h" "#if defined(BASE64_STATIC_DEFINE)" "#if 0")
endif()

vcpkg_cmake_config_fixup(
	PACKAGE_NAME base64
	CONFIG_PATH "lib/cmake/base64"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
