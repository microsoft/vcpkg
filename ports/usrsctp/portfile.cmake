vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO sctplab/usrsctp
    REF c8aebc95f877c7d506942d84b40e3ae6e5cfc9c7 # 2026-11-23
    SHA512 b567c032923f762dfbc2f7f4322a2d2766cfb36401006b83cb1d6e47cd51f88169856ff097de3b68e438cd067f5ad20ead4c6b65f0917752feafcc570fe6f171
    HEAD_REF master
    PATCHES
        fix_export.patch
        mingw.diff
        clang-gnu-driver.patch
        pkgconfig-libs.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH ${SOURCE_PATH}
    OPTIONS
        -Dsctp_werror=OFF
        -Dsctp_build_programs=OFF
)

vcpkg_cmake_install()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE.md"
    "${SOURCE_PATH}/usrsctplib/netinet/sctp_auth.c"
    "${SOURCE_PATH}/usrsctplib/netinet/sctp_lock_userspace.h"
    "${SOURCE_PATH}/usrsctplib/netinet/sctp_sha1.c"
    "${SOURCE_PATH}/usrsctplib/netinet/sctp_ss_functions.c"
    "${SOURCE_PATH}/usrsctplib/user_environment.c"
    "${SOURCE_PATH}/usrsctplib/user_ip6_var.h"
    "${SOURCE_PATH}/usrsctplib/user_malloc.h"
    "${SOURCE_PATH}/usrsctplib/user_queue.h"
    "${SOURCE_PATH}/usrsctplib/user_route.h"
    "${SOURCE_PATH}/usrsctplib/user_socket.c"
)

vcpkg_copy_pdbs()

vcpkg_fixup_pkgconfig()
vcpkg_cmake_config_fixup(PACKAGE_NAME unofficial-${PORT} CONFIG_PATH share/unofficial-${PORT})
