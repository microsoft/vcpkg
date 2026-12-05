set(VCPKG_BUILD_TYPE release) # header-only

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO cwapi2d/cwapi2dcpp
    REF fa5d3296dfa1f62627507f2e90b254116d392471
    SHA512 4ff695953f82d3db56772f1f368b629948548defacb7c435949ad571260b3785b042093790a8df0928946245b5729560709627936328764952a4eb8e5c2fa842
    HEAD_REF main
)

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}")

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(CONFIG_PATH share/cmake/CwAPI2D)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
