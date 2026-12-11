vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO MolecularMatters/raw_pdb
    REF 43cc59b7037238ad84e1d5abe10711a06d998fa0
    SHA512 04c7bd7d82598692069b7e371f90deb316dea450c1bafc1b1f6be06a392b3227c7fd547d24b22e77bc70ebdd13193c01a2f72ba26b6d0acfb14ac1398e1cac40
    HEAD_REF main
    PATCHES
        install-and-export.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DRAWPDB_BUILD_EXAMPLES=OFF
)
vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(PACKAGE_NAME unofficial-raw-pdb CONFIG_PATH share/unofficial-raw-pdb)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
