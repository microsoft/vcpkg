vcpkg_from_gitlab(
    OUT_SOURCE_PATH SOURCE_PATH
    GITLAB_URL https://code.videolan.org
    REPO videolan/libdvdread
    REF "${VERSION}"
    SHA512 221296092ec40f96b404389ee1985b3d63c87f49d28ffb6e455eec4f9338023da8cd40709ca2ff7a0a23cadbe63d71f237f3f39df4483834995facee1897b256
    HEAD_REF master
)

vcpkg_configure_meson(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -Denable_docs=false
        -Dlibdvdcss=enabled
)

vcpkg_install_meson()

vcpkg_copy_pdbs()
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
