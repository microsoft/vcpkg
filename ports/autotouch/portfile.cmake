set(VCPKG_BUILD_TYPE release) # header-only

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Autotouch-AI/autotouch-cpp
    REF "v${VERSION}"
    SHA512 b807b2c7745d67907dfc5792db641c7296b57ff9dd76927d7e1f434fa64bed11eafa34674e367194886be7462765bbeafa14e4e9a2a61b0fcf1848a1b0f13446
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DAUTOTOUCH_BUILD_TESTS=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME autotouch
    CONFIG_PATH lib/cmake/autotouch
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
