# ImGui and ImPlot are static libraries. Keep their contexts shared with the application.
vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO vsg-dev/vsgImGui
    REF "v${VERSION}"
    SHA512 89f0dc7bc63fb7bd22de9dcf7530abb7bfa1268d9307c3d19e8c2dee1d13870900314700066f3882137e58287fc7619aae9b810a68cae5c1365c1cc9f586b2a1
    HEAD_REF master
    PATCHES
        devendor.patch
)
foreach(header IN ITEMS imgui.h implot.h)
    file(WRITE "${SOURCE_PATH}/include/vsgImGui/${header}" "#pragma once\n#include <${header}>\n")
endforeach()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)
vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(CONFIG_PATH "lib/cmake/vsgImGui")

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
