vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO SlickQuant/oanda-v20-cpp
    REF "v${VERSION}"
    SHA512 d5131cc9bc7f10781583288417c4496c2f57a8c0d6911e35237e46a19690c84182920c521d0b4920f4bb1f2b642ba9ca1aab53f34407c07120b104af0a2b1ce4
    HEAD_REF main
    PATCHES
        use-vcpkg-dependencies.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DOANDA_V20_CPP_BUILD_TESTS=OFF
        -DOANDA_V20_CPP_BUILD_EXAMPLES=OFF
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(PACKAGE_NAME oanda-v20-cpp CONFIG_PATH lib/cmake/oanda-v20-cpp)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/share/oanda-v20-cpp/licenses"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE" "${SOURCE_PATH}/spec/LICENSE.txt")
