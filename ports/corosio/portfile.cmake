vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO cppalliance/corosio
    REF 4f4c2529ef604d6e9735e91aea1e9104fe084208
    SHA512 d0684705ba7a48d648afe814da975b1699afde601dd8d1f10045c0ff32c2aaabad6b0d8a27857e92f7c2d5f44a132d8a803fa0784c26cb87807d3a318c3a90f0
    HEAD_REF develop
    PATCHES patches/find-capy-package.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBOOST_COROSIO_BUILD_TESTS=OFF
        -DBOOST_COROSIO_BUILD_EXAMPLES=OFF
        -DBOOST_COROSIO_BUILD_BENCH=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_OpenSSL=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_WolfSSL=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_liburing=ON
    MAYBE_UNUSED_VARIABLES
        CMAKE_DISABLE_FIND_PACKAGE_liburing
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME boost_corosio
    CONFIG_PATH lib/cmake/boost_corosio
)
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE_1_0.txt")
