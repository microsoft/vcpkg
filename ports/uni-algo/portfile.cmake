vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO jhtrace/uni-algo
    REF "v${VERSION}"
    SHA512 a0663c9e80b9868957f5075cfa312bbc6be05d0e5baa8a3702cf3ce393012697ae674693a11bfe9a22aeb9d1185ebd93575049ab178b50cdacf3941840f711d3
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DUNI_ALGO_INSTALL=ON
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(NO_PREFIX_CORRECTION)

vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
