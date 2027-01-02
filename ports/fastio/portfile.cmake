set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO cppfastio/fast_io
    REF e1b93390916012e8d50bb09b071af4f1ec45f097
    SHA512 8ef2a1f08bb6272438fcc99d4a73bb63d5734488bc3441e2eba7b796a75a16bceac981e9be59126ed3373a5ebf976a644bb1906c8bccf5a1f5d5cf3064978e6a
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/license.txt")
