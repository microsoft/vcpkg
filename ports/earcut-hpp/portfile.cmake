set(VCPKG_BUILD_TYPE release) # header-only

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mapbox/earcut.hpp
    REF "v${VERSION}"
    SHA512 f38bedb520e2f467286acfe39f3b0201f66f82790961f4d3a055a6c48eda9a1b440583ebc1a548b36919eb2a0523c770d6187cefc00a7dd3d8b2d3a6114f37a3
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DEARCUT_BUILD_TESTS=OFF
        -DEARCUT_BUILD_BENCH=OFF
        -DEARCUT_BUILD_VIZ=OFF
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME earcut_hpp
    CONFIG_PATH share/cmake/earcut_hpp
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
