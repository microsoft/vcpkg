vcpkg_download_distfile(ARCHIVE
    URLS "https://download.gnome.org/sources/libgsf/1.14/libgsf-${VERSION}.tar.xz"
    FILENAME "libgsf-${VERSION}.tar.xz"
    SHA512 cd055f4d55c775ef95555bf603181dd9ea97bba55f9258130a23ed5e69b84efb9479c96f49d9b2151aa8adb5717093d7e1243288805da674bbef4498e665dd8a
)

vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    PATCHES build.patch
)

set(ENV{ACLOCAL} "aclocal -I \"${CURRENT_INSTALLED_DIR}/share/aclocal/\"")
set(ENV{AUTOPOINT} true)
set(ENV{GTKDOCIZE} true)

vcpkg_make_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    AUTORECONF
    OPTIONS
        --disable-gtk-doc
        --disable-introspection
        # Upstream's catalog lookup is not relocatable.
        --disable-nls
        --disable-schemas-install
        --disable-scrollkeeper
        --without-gdk-pixbuf
        LIBEXE=no
)
vcpkg_make_install()
vcpkg_copy_pdbs()
vcpkg_fixup_pkgconfig()

if(VCPKG_TARGET_IS_WINDOWS AND VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/libgsf-1/gsf/gsf-utils.h"
        "extern int libgsf_"
        "extern __declspec(dllimport) int libgsf_"
    )
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/libgsf-1/gsf/gsf-opendoc-utils.h"
        "extern GsfXMLInNS gsf_ooo_ns[];"
        "extern __declspec(dllimport) GsfXMLInNS gsf_ooo_ns[];"
    )
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
