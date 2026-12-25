vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO tobias-loew/flags
    REF v1.0.0
    SHA512 cc353e312b4bec6d66fb5e7b5e1d5ad8bd1010efbad5ca8918e33fb82b0573d8f1f0e064d1a95e8181fb659baf4d470636f19f300dd0067dd4a0b23919783d29
    HEAD_REF main
    PATCHES add-install-configuration.patch
)

set(VCPKG_BUILD_TYPE release) # header-only

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE_1_0.txt")
