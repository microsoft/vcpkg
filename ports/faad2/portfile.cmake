vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO FreewareAdvancedAudio/faad2
    REF "${VERSION}"
    SHA512 19f66bf811b3debf2230debba2f9978c06172444be5fbd8046112e4e01736a81ef302bde66221742d132fd06e4c8167bc79f76a1434a6e7ff16fcd13cf5ef9e7
    HEAD_REF master
    PATCHES
        fix-arm-thumb-inline-asm.patch
        fix-math-library-linkage.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()

vcpkg_copy_pdbs()
vcpkg_fixup_pkgconfig()

if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_copy_tools(TOOL_NAMES faad_cli AUTO_CLEAN)
else()
    vcpkg_copy_tools(TOOL_NAMES faad AUTO_CLEAN)
endif()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
