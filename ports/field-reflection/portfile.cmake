vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO yosh-matsuda/field-reflection
    REF "v${VERSION}"
    SHA512 a5cf386ec26f3709b257d5de50d6353bffa917bc3c7d4db7c0ad3c184ec46455a263fc90787a9cd2ab8cb4b30140aa526e640f0d55ff8700399d2bc47597b4f0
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
