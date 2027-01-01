vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO lsqyling/coronet
    REF "v${VERSION}"
    SHA512 e74e2f6ead9c118acca318de29f40a93d1c3e75524024d27e29a342f798bc02f842d10458b91aa9737f95b43614f13b4a34c4e990f75da94d42587ff78c06668
    HEAD_REF main
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        tls CORONET_WITH_TLS
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DCORONET_DEVELOPER_MODE=OFF
        -DCORONET_IOURING=OFF
        -DCORONET_USE_MIMALLOC=OFF
        -DCORONET_NATIVE_ARCH=OFF
        -DCORONET_BUILD_TESTS=OFF
        -DCORONET_BUILD_BENCHMARKS=OFF
        -DCORONET_BUILD_STRESS_TESTS=OFF
        -DCORONET_BUILD_EXAMPLES=OFF
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(
    CONFIG_PATH lib/cmake/coronet
    PACKAGE_NAME coronet
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage"
    DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}"
)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE"
    "${SOURCE_PATH}/NOTICE"
)
