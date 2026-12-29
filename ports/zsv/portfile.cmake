vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO liquidaty/zsv
    REF "v${VERSION}"
    SHA512 627180d9e0ff445606a54c0576252ff926b398984e38514416b97fa9f580820ca0b072c158d1591b91b86b7399fc77a1cdfe20ff14e0bf45333463b3820e53fa
    HEAD_REF main
)

file(COPY
    "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt"
    "${CMAKE_CURRENT_LIST_DIR}/zsv-config.cmake.in"
    "${CMAKE_CURRENT_LIST_DIR}/zsv.pc.in"
    DESTINATION "${SOURCE_PATH}"
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS "-DZSV_VERSION=${VERSION}"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH "lib/cmake/zsv")
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
