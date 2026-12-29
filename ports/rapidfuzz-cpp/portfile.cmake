vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO maxbachmann/rapidfuzz-cpp
    REF "v${VERSION}"
    SHA512 8ac55135f3b2c1fe78c6d5c5212eef6bad4cdc664bd1a09c5b5042b5a867e9bb92c11d23a3a9be58c2d521946265cf37e6dd14fe8362d669c1e026fe69d3f48a
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME rapidfuzz
    CONFIG_PATH lib/cmake/rapidfuzz
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib/")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
