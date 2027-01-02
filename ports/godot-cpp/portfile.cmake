vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO godotengine/godot-cpp
    REF "${VERSION}-stable"
    SHA512 0a4662e2ce2a947fc179a76d188acf23e6e3d38b29a6fb4b6a8cebd30ce699cc79262204a63ad0dc67bc088728747cfb781944711ce984e350d51e0c0dc6c06b
    HEAD_REF master
    PATCHES
        packagable.patch
        isolate-ok-color.patch
)

vcpkg_find_acquire_program(PYTHON3)

set(platform_options "")
if(VCPKG_TARGET_IS_LINUX)
    # Let the consumer toolchain select the C++ runtime linkage.
    list(APPEND platform_options "-DGODOTCPP_USE_STATIC_CPP=OFF")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DPython3_EXECUTABLE=${PYTHON3}"
        "-DGODOTCPP_API_VERSION=4.4"
        ${platform_options}
    OPTIONS_RELEASE
        "-DGODOTCPP_TARGET=template_release"
    OPTIONS_DEBUG
        "-DGODOTCPP_TARGET=template_debug"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME "unofficial-${PORT}")
vcpkg_copy_pdbs()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/include/godot_cpp/thirdparty/misc"
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
        "${SOURCE_PATH}/include/godot_cpp/thirdparty/misc/ok_color.h"
)
