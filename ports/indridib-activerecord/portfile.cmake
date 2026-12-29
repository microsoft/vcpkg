# The library has no export macros, so it is built static on every triplet.
vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO indridib/activerecord
    REF "v${VERSION}"
    SHA512 4bed2995d1ed3ed922d81347d91c06de48d8f5d12b336627fa6dae8eeb926de1c8bc2c16217ec7496a0426c6ee54ad7a55dc54f8c4e61e91922116cf13c80087
    HEAD_REF main
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        mysql      AR_MYSQL
        postgresql AR_POSTGRES
        mssql      AR_MSSQL
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DAR_SQLITE=ON
        -DAR_BUILD_TESTS=OFF
        -DAR_BUILD_EXAMPLES=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME activerecord CONFIG_PATH lib/cmake/activerecord)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(TOUCH "${CURRENT_PACKAGES_DIR}/share/${PORT}/usage-accurate")
