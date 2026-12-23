vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO FastCGI-Archives/fcgi2
    REF "${VERSION}"
    SHA512   4f6038f09f2ad1c514b598f0ad954a712bb410009155ba2266ad225dcb952d927277ad05c34c281f187a27cc671b53fd4697679b99e3311740553ff2a998c6fe
    HEAD_REF master
    PATCHES
        dll.patch # https://github.com/FastCGI-Archives/fcgi2/pull/82
)

# Check build system first
if(VCPKG_TARGET_IS_OSX)
  message("${PORT} currently requires the following library from the system package manager:\n    gettext\n    automake\n    libtool\n\nIt can be installed with brew install gettext automake libtool")
elseif(NOT VCPKG_TARGET_IS_WINDOWS)
  message("${PORT} currently requires the following library from the system package manager:\n    gettext\n    automake\n    libtool\n    libtool-bin\n\nIt can be installed with apt-get install gettext automake libtool libtool-bin")
endif()

vcpkg_make_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    AUTORECONF
    COPY_SOURCE
    OPTIONS
        --disable-examples
)

vcpkg_make_install()

# switch ${PORT} into /${PORT}
file(RENAME "${CURRENT_PACKAGES_DIR}/include" "${CURRENT_PACKAGES_DIR}/include2")
file(MAKE_DIRECTORY "${CURRENT_PACKAGES_DIR}/include")
file(RENAME "${CURRENT_PACKAGES_DIR}/include2" "${CURRENT_PACKAGES_DIR}/include/${PORT}")

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")
vcpkg_fixup_pkgconfig()

file(GLOB pkgconfig_files
    "${CURRENT_PACKAGES_DIR}/lib/pkgconfig/*.pc"
    "${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig/*.pc"
)
foreach(pkgconfig_file IN LISTS pkgconfig_files)
    if(pkgconfig_file MATCHES "/debug/lib/pkgconfig/")
        vcpkg_replace_string("${pkgconfig_file}" "includedir=\${exec_prefix}/include" "includedir=\${prefix}/../include")
    else()
        vcpkg_replace_string("${pkgconfig_file}" "includedir=\${exec_prefix}/include" "includedir=\${prefix}/include")
    endif()

    get_filename_component(pkgconfig_name "${pkgconfig_file}" NAME)
    if(VCPKG_LIBRARY_LINKAGE STREQUAL "static" AND pkgconfig_name STREQUAL "fcgi++.pc")
        vcpkg_replace_string("${pkgconfig_file}" "Libs:" "Requires: fcgi\nLibs:")
    endif()
endforeach()

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static" AND VCPKG_TARGET_IS_WINDOWS)
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/${PORT}/fcgiapp.h" "defined(LIBFCGI_STATIC)" "1")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/${PORT}/fcgios.h" "defined(LIBFCGI_STATIC)" "1")
endif()
vcpkg_copy_tool_dependencies("${CURRENT_PACKAGES_DIR}/tools/${PORT}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md" "${SOURCE_PATH}/include/fcgio.h")
