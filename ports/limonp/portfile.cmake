vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO yanyiwu/limonp
    REF 9d74077dfcdf8073536c97a00bb79d7a3c3fdaba
    SHA512 87d6279af0db03bdf0771910bef8c30138bf5d4439a924af4ce5baa6e131cd8da97e0dc1d3b7e623cbbdc2574730443931bb9300b469e6ea816e91af51a86191
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DENABLE_UNIT_TESTS=OFF
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(
    PACKAGE_NAME limonp
    CONFIG_PATH lib/cmake/limonp
)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/lib"
    "${CURRENT_PACKAGES_DIR}/debug"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
