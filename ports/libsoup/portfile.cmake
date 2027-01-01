string(REGEX MATCH [[^[0-9][0-9]*\.[1-9][0-9]*]] VERSION_MAJOR_MINOR ${VERSION})
vcpkg_download_distfile(ARCHIVE
    URLS
        "https://download.gnome.org/sources/${PORT}/${VERSION_MAJOR_MINOR}/${PORT}-${VERSION}.tar.xz"
        "https://www.mirrorservice.org/sites/ftp.gnome.org/pub/GNOME/sources/${PORT}/${VERSION_MAJOR_MINOR}/${PORT}-${VERSION}.tar.xz"
    FILENAME "GNOME-${PORT}-${VERSION}.tar.xz"
    SHA512 34c23058bb66c7ed88152bdd38d65553c7b066b03bbb080bb746f691fb1b38daad6fdf6e16cc3d7ca18dcd7f115a5fb146f0a0b56bdca306a35e1f9cec6dfe1d
)

vcpkg_extract_source_archive(SOURCE_PATH ARCHIVE "${ARCHIVE}")

set(meson_options)
if("zstd" IN_LIST FEATURES)
    list(APPEND meson_options "-Dzstd=enabled")
else()
    list(APPEND meson_options "-Dzstd=disabled")
endif()
if("brotli" IN_LIST FEATURES)
    list(APPEND meson_options "-Dbrotli=enabled")
else()
    list(APPEND meson_options "-Dbrotli=disabled")
endif()

vcpkg_configure_meson(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -Dautobahn=disabled
        -Ddoc_tests=false
        -Ddocs=disabled
        -Dgssapi=disabled
        -Dintrospection=disabled
        -Dntlm=disabled
        -Dpkcs11_tests=disabled
        -Dsysprof=disabled
        -Dtests=false
        -Dtls_check=false
        -Dvapi=disabled
        ${meson_options}
    ADDITIONAL_BINARIES
        "glib-compile-schemas = '${CURRENT_HOST_INSTALLED_DIR}/tools/glib/glib-compile-schemas${VCPKG_HOST_EXECUTABLE_SUFFIX}'"
        "glib-compile-resources = '${CURRENT_HOST_INSTALLED_DIR}/tools/glib/glib-compile-resources${VCPKG_HOST_EXECUTABLE_SUFFIX}'"
        "gdbus-codegen = '${CURRENT_HOST_INSTALLED_DIR}/tools/glib/gdbus-codegen'"
        "glib-genmarshal = '${CURRENT_HOST_INSTALLED_DIR}/tools/glib/glib-genmarshal'"
        "glib-mkenums = '${CURRENT_HOST_INSTALLED_DIR}/tools/glib/glib-mkenums'"
    ADDITIONAL_BINARIES_DEBUG
        "gio-querymodules = '${CURRENT_HOST_INSTALLED_DIR}/debug/tools/glib/gio-querymodules${VCPKG_HOST_EXECUTABLE_SUFFIX}'"
    ADDITIONAL_BINARIES_RELEASE
        "gio-querymodules = '${CURRENT_HOST_INSTALLED_DIR}/tools/glib/gio-querymodules${VCPKG_HOST_EXECUTABLE_SUFFIX}'"
)

vcpkg_install_meson()
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/COPYING"
        "${SOURCE_PATH}/libsoup/websocket/soup-websocket.h"
    COMMENT "The shipped WebSocket header and implementation are licensed under LGPL-2.1-or-later. The upstream release does not include the full LGPL-2.1 text; it can be obtained from https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt."
)
