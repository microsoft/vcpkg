vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO maxbachmann/rapidfuzz-cpp
    REF "v${VERSION}"
    SHA512 aadcdabc7d74ea13114d7a3ff9e23a328d8ccc8947a04e77367bc8f72a05ad8ec3b8af314008dd50232d4339023b2d89a2278f10c8ed2c6ec7c8d1a9a0c3d977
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
