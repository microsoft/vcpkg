set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO ros/urdfdom_headers
    REF "${VERSION}"
    SHA512 22a6be54008ecd0e2b36fcffc4fd51c9af6ef86dfb92957fb4d27910e020c4079c6b25225e40c120e345e6703b9e07b7bd942a3b9c970ec2575ffadc48132e28
    HEAD_REF rolling
    PATCHES
        fix-include-path.patch
)

# The 1.1.3 release still reports 1.1.2 in its CMake and pkg-config metadata.
if(NOT VCPKG_USE_HEAD_VERSION)
    vcpkg_replace_string("${SOURCE_PATH}/CMakeLists.txt"
        [[set (URDF_VERSION ${URDF_MAJOR_VERSION}.${URDF_MINOR_VERSION}.${URDF_PATCH_VERSION})]]
        "set (URDF_VERSION ${VERSION})"
    )
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS_RELEASE
        -DCMAKE_INSTALL_LIBDIR=share
)

vcpkg_cmake_install()

if(EXISTS "${CURRENT_PACKAGES_DIR}/CMake")
    vcpkg_cmake_config_fixup(CONFIG_PATH CMake PACKAGE_NAME urdfdom_headers)
else()
    vcpkg_cmake_config_fixup(CONFIG_PATH share/urdfdom_headers/cmake PACKAGE_NAME urdfdom_headers)
endif()

vcpkg_fixup_pkgconfig()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
