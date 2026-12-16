vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO jhtrace/uni-algo
    REF "v${VERSION}"
    SHA512 e8dc86fa5bf393840ff043d05c8f52bccf9c79c71055a773309c80ddf8ce66d816abfc9b261f945cae8aa44b4dd7f0005800658c9c5c3726a20fe8fb0d2f0583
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

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE.md"
    "${SOURCE_PATH}/include/uni_algo/impl/data/LICENSE.txt"
)
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
