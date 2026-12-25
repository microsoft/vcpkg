vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO yosh-matsuda/cpp-yyjson
    REF "v${VERSION}"
    SHA512 1a37b5f4c79783aebfa527ceb90aa911ea9ff213ea72862e66a94ebab44fb5739550d4a4c9f57342a4f5b874fda26e25d0820f3e7831a39db50483f8b1df98c0
    HEAD_REF main
    PATCHES use-field-reflection.patch
)

file(REMOVE "${SOURCE_PATH}/include/field_reflection.hpp")

set(build_codegen OFF)
if("codegen" IN_LIST FEATURES AND NOT VCPKG_CROSSCOMPILING)
    set(build_codegen ON)
endif()

# The SIMD fork uses yyjson_simd_ and unsafe_yyjson_simd_ symbols instead of upstream yyjson names.
# Keep its headers under this port's include path so both libraries can share a translation unit.
vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DCPPYYJSON_BUILD_TEST=OFF
        -DCPPYYJSON_USE_BUNDLED_YYJSON=ON
        -DCMAKE_INSTALL_INCLUDEDIR=include/${PORT}
    OPTIONS_RELEASE
        -DCPPYYJSON_BUILD_CODEGEN=${build_codegen}
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cpp_yyjson CONFIG_PATH lib/cmake/cpp_yyjson)
if(build_codegen)
    vcpkg_copy_tools(TOOL_NAMES cpp-yyjson-codegen AUTO_CLEAN)
elseif("codegen" IN_LIST FEATURES)
    # The target cannot run its own generator. Resolve the host tool relative to the installed config.
    file(APPEND "${CURRENT_PACKAGES_DIR}/share/cpp_yyjson/cpp_yyjsonConfig.cmake"
        "\nif(NOT CPPYYJSON_CODEGEN_EXECUTABLE)\n"
        "    set(CPPYYJSON_CODEGEN_EXECUTABLE \"\${CMAKE_CURRENT_LIST_DIR}/../../../${HOST_TRIPLET}/tools/${PORT}/cpp-yyjson-codegen${VCPKG_HOST_EXECUTABLE_SUFFIX}\")\n"
        "endif()\n"
    )
endif()
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share")
vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
        "${SOURCE_PATH}/LICENSE-xjb"
        "${SOURCE_PATH}/include/yyjson_simd.h"
)
