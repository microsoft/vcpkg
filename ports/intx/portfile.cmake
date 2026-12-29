set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO chfast/intx
    REF "v${VERSION}"
    SHA512 7193ab783c2c98c780cd595bbc84ebcd1c5893b554465a243bbe11f4a66c78c89f4e016f02afd676d873152dc4d3463cdc3784f201d4283613317e7d90a0b1da
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DINTX_BENCHMARKING=OFF
        -DINTX_FUZZING=OFF
        -DINTX_INSTALL=ON
        -DINTX_TESTING=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/intx)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
