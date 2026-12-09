vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO bitfactory-software/anyxx
    REF "${VERSION}"
    SHA512 1f0f62fa8f9fe9384ba4c42d07c8ddb4caad57dbfbaced63a65aba1f5436206a90c202516ac578180ed57d825c71fb2a86a8ac27238edd6dfc0bcabee1894161
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -Danyxx_ENABLE_CLANG_TIDY=OFF
        -Danyxx_ENABLE_CPPCHECK=OFF
        -Danyxx_ENABLE_CACHE=OFF)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(PACKAGE_NAME "anyxx")

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
