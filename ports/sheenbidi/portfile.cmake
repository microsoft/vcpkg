vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Tehreer/SheenBidi
    REF "v${VERSION}"
    SHA512 e8561ac068fa94d0843bb583e9e3cf89b495ca81f790e4fa852f180b1ed4c52baa3d3cd968b276924c438890dedb83b68eeed32ccc15b2aef05f4d8f8234af91
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        "text-api" SB_CONFIG_EXPERIMENTAL_TEXT_API
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DSB_CONFIG_UNITY=ON
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/SheenBidi)
vcpkg_fixup_pkgconfig()
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
        "${SOURCE_PATH}/NOTICE"
    COMMENT "The compiled Unicode data tables are licensed under Unicode-3.0. The upstream release does not include the full notice; see https://www.unicode.org/license.txt."
)
