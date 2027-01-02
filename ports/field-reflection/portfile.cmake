vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO yosh-matsuda/field-reflection
    REF "v${VERSION}"
    SHA512 f403fd9a5c864b97ee9fae8d32057a0aa02a0dfb49677ec63d1d29704f62c38cd8061bcd1844d8d105f07bffe9138293e200b0af342b1a04b7045547aef51151
    HEAD_REF main
)

set(VCPKG_BUILD_TYPE release)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS -DFIELD_RFL_BUILD_TEST=OFF
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME field_reflection CONFIG_PATH lib/cmake/field_reflection)
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
