# Header-only library
set(VCPKG_BUILD_TYPE release)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO deretame/exec-conduit
    REF "v${VERSION}"
    SHA512 475f11e3783f445c23d0cceb0f22c6355f6f652f428a8c394f5dd0bdf83811d4f56c78bdf497852d23da56664297c730bbb747492a702e6b9c8e40a74aa518b8
    HEAD_REF main
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        "bridge"          EXEC_CONDUIT_ENABLE_BRIDGE
        "concurrentqueue" EXEC_CONDUIT_ENABLE_CONCURRENTQUEUE
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DEXEC_CONDUIT_USE_STD_EXECUTION=OFF
        -DEXEC_CONDUIT_BUILD_TESTS=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH "lib/cmake/exec-conduit")

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug" "${CURRENT_PACKAGES_DIR}/lib")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
