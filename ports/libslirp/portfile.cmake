vcpkg_from_gitlab(
    GITLAB_URL https://gitlab.freedesktop.org
    OUT_SOURCE_PATH SOURCE_PATH
    REPO slirp/libslirp
    REF "v${VERSION}"
    SHA512 a148312ab77989d071b8b7553f8304aac5ece5463112b17fe8037578d7578e1e3048af6213a537ba951521177a4163b21885d1e19baa608137fb04bec22c9d66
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
