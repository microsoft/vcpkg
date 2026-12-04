vcpkg_from_gitlab(
    GITLAB_URL https://gitlab.freedesktop.org
    OUT_SOURCE_PATH SOURCE_PATH
    REPO slirp/libslirp
    REF "v${VERSION}"
    SHA512 f722c89cefa08be34884bce0339f1016c3ee5d7ae49e1a14a3510441bd8515e02b3d906d6c0703a8103bd619a75132d025153c1a6ecb88cc1591ba51e334a1aa
    HEAD_REF master
    PATCHES
        force-disable-valgrind.patch
)

if(VCPKG_HOST_IS_WINDOWS)
    vcpkg_acquire_msys(MSYS_ROOT)
    vcpkg_add_to_path("${MSYS_ROOT}/usr/bin")
endif()

vcpkg_configure_meson(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${OPTIONS}
)

vcpkg_install_meson(ADD_BIN_TO_PATH)

vcpkg_fixup_pkgconfig()

vcpkg_copy_pdbs()

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/COPYRIGHT"
        "${SOURCE_PATH}/LICENSE"
        "${SOURCE_PATH}/src/arp_table.c"
        "${SOURCE_PATH}/src/bootp.c"
        "${SOURCE_PATH}/src/dnssearch.c"
        "${SOURCE_PATH}/src/slirp.c"
        "${SOURCE_PATH}/src/state.c"
        "${SOURCE_PATH}/src/stream.c"
        "${SOURCE_PATH}/src/tftp.c"
        "${SOURCE_PATH}/src/util.c"
        "${SOURCE_PATH}/src/util.h"
)
