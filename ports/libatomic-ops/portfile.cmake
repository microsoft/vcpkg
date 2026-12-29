vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO bdwgc/libatomic_ops
    REF "v${VERSION}"
    SHA512 7ee27c063125572c212e55ce8379908c26f9c459362867ce8fab3c59bcc7e2c822a806a473d3550def5697893ddedb9b6288eb6888b065a7945cbd1b48ec561a
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -Denable_docs=OFF
    OPTIONS_DEBUG
        -Dinstall_headers=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME atomic_ops CONFIG_PATH lib/cmake/atomic_ops)
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_fixup_pkgconfig()

file(INSTALL "${SOURCE_PATH}/LICENSE" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}" RENAME copyright)
