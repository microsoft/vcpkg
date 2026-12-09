vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO AlexInLog/ReactivePlusPlus
    REF "v${VERSION}"
    SHA512 500901517641e504c7f470f9a17c5f07c829eb6e380e3067380632498016e16a449898d492fb289a46dc46f5eb810736ff3adeeb82dfaa849904c09b987c3f20
    HEAD_REF v2
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME RPP CONFIG_PATH share/RPP)
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug")
file(GLOB_RECURSE CMAKE_LISTS "${CURRENT_PACKAGES_DIR}/include/CMakeLists.txt")
file(REMOVE ${CMAKE_LISTS})

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
