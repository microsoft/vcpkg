vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO chadwickbureau/chadwick
    REF "v${VERSION}"
    SHA512 d2020822dda9bb445bdbd172f1a0a79857e8c1a86922b5ba865c9c9a01964926409afe587259200090171669ab4bb4f8189e5dcf3911d2949fc8b03cfc7941d2
    HEAD_REF master
)

set(OPTIONS "CFLAGS=\$CFLAGS -fgnu89-inline")
set(MAKE_OPTIONS)
if(VCPKG_TARGET_IS_WINDOWS)
    list(APPEND MAKE_OPTIONS "AM_LDFLAGS=-no-undefined")
endif()
if(VCPKG_TARGET_IS_OSX)
    list(APPEND OPTIONS "LDFLAGS=\$LDFLAGS -Wl,-headerpad_max_install_names")
endif()

vcpkg_configure_make(
    SOURCE_PATH "${SOURCE_PATH}"
    AUTOCONFIG
    OPTIONS
        ${OPTIONS}
)

vcpkg_install_make(OPTIONS ${MAKE_OPTIONS})

vcpkg_copy_tool_dependencies("${CURRENT_PACKAGES_DIR}/tools/${PORT}/bin")

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/tools/${PORT}/debug")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
