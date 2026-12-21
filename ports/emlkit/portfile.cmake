vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Aditya7129p/emlkit
    REF "v${VERSION}"
    SHA512 f97fd8b73defc5e48fc610170924adb30eabe8f935e4c7ddcd750cb89de513d5db4577eb9d8cd1590443f55e6fff6d78ce8471fd79802a7b0ff6ceba2de31ee2
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DEML_BUILD_CLI=OFF
        -DEML_BUILD_TESTS=OFF
        -DEML_BUILD_BENCHMARKS=OFF
        -DEML_BUILD_EXAMPLES=OFF
        -DEML_BUILD_C_API=OFF
        -DEML_WITH_GTEST=OFF
        -DEML_WITH_GBENCH=OFF
        -DEML_USE_OPENMP=OFF
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(CONFIG_PATH "lib/cmake/eml")
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
