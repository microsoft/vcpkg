# Only static libraries are supported.
# See https://github.com/nanodbc/nanodbc/issues/13
vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO nanodbc/nanodbc
    REF "v${VERSION}"
    SHA512 dea2761064efa10f451fdacd29c61f43c64a9b20a6831a74b778a89f53a91a90baf53206f5ed40c8ed1455b1fd180b0c29ea6293523be312992ae0f24163362e
    HEAD_REF main
	PATCHES
		use-vcpkg-unixodbc.patch
)

vcpkg_list(SET options)

if(DEFINED NANODBC_ODBC_VERSION)
    list(APPEND options -DNANODBC_ODBC_VERSION=${NANODBC_ODBC_VERSION})
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DNANODBC_BUILD_EXAMPLES=OFF
        -DNANODBC_BUILD_TESTS=OFF
        -DNANODBC_ENABLE_UNICODE=OFF
        ${options}
)

vcpkg_cmake_install()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/${PORT})

file(READ "${CURRENT_PACKAGES_DIR}/share/${PORT}/${PORT}-config.cmake" PORT_CONFIG)
file(WRITE "${CURRENT_PACKAGES_DIR}/share/${PORT}/${PORT}-config.cmake" "
include(CMakeFindDependencyMacro)
if(WIN32)
    find_dependency(ODBC)
else()
    find_dependency(unofficial-unixodbc CONFIG)
endif()
${PORT_CONFIG}
")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
