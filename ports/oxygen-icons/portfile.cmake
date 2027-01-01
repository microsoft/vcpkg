set(VCPKG_BUILD_TYPE release) # Only icons and data files

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/oxygen-icons
    REF "v${VERSION}"
    SHA512 5279fe56802218b07d852ce0cafb534d75677273fa67293569cc09f105ae85c3b6fb9903516e1f72bde264d18f913b4440138fa1ae371bae9784a8e6732ea766
    HEAD_REF master
    PATCHES
        optional-autotests.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
)

vcpkg_cmake_install()

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING" ${LICENSE_FILES})
