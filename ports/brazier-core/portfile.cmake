vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO brazier-tech/brazier
    REF "v${VERSION}"
    SHA512 d97f1fb6e416fccb9f5f09663e824eaa491e6b2831a4d6726c4630a4f83ccfae55e2d3c074aec40719bd97d0abbd9ce965a7b82ce668cee6d57f68cec3816826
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
