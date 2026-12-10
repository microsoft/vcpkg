vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mavlink/MAVSDK
    REF "v${VERSION}"
    SHA512 5ed64f83e134aca24d635cb74ed6ea456c908d3d80c4dd509be4f44130cf45bd41fd982345bf7585fc720d8a7197ae7952977dc97b4479f0671affb124ab4933
    HEAD_REF main
    PATCHES
        no-mavlink-headers-copy.patch
        remove-picosha2.patch
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    INVERTED_FEATURES
        curl BUILD_WITHOUT_CURL
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/cpp"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DSUPERBUILD=OFF
        -DBUILD_MAVSDK_SERVER=OFF
        -DBUILD_TESTING=OFF
        -DCCACHE=OFF
        "-DMAVSDK_VERSION=v${VERSION}"
        "-DMAVLINK_XML_PATH=${CURRENT_INSTALLED_DIR}/share/mavlink/message_definitions/v1.0"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/MAVSDK)
vcpkg_fixup_pkgconfig()
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
