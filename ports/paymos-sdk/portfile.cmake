set(VCPKG_BUILD_TYPE release)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Paymos-labs/cpp-sdk
    REF "v${VERSION}"
    SHA512 f4422b8ca6951ddea0c2fa9bd837feede3ef0e137b8064df55f73c76f4d732cbf4e765f9e0c9df194a32f77c26fb35c518ce5dc408193427d147e4c25f423bc4
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DPAYMOS_BUILD_TESTS=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME paymos-sdk
    CONFIG_PATH lib/cmake/paymos-sdk
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
