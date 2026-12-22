vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO brazier-tech/brazier
    REF "v${VERSION}"
    SHA512 9b4f5aa1369825108efd5c41beef9159862b40dc813e2fe5e1c3c053bd298d34f696a3f634cef53e84f4b64c4dbb0cc14853dd37f65b3a1156d1064e72daa198
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/brazier"
    OPTIONS
        -DBUILD_TESTS=OFF
        -DBUILD_APP=OFF
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE"
    "${SOURCE_PATH}/COPYING"
)
