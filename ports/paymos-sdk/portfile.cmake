set(VCPKG_BUILD_TYPE release)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Paymos-labs/cpp-sdk
    REF "v${VERSION}"
    SHA512 e3681d5144b17f71c204cab111a4118aed2068b7da458a2dc58f85f4a1f19771203d750c43f6e32729667632d6724f6b74a11ab30a076912dda217ff227224c4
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
