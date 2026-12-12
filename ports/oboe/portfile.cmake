vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO google/oboe
    REF "${VERSION}"
    SHA512 c15d23ec7fc68a957ccef8871da3f71fff4911379662cb98acdbddca65a28fa9a12ca74b90866253bb9c7fc9c88256dc40556e205111c6adcbc6d99703d86cb1
    HEAD_REF master
    PATCHES
        fix_install.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
