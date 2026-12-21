vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO oneapi-src/level-zero
    REF "v${VERSION}"
    SHA512 bd51b6a2f80491549e003de8716ea4b0a7fafc2f9125c8e26aa935e3e0c4ebc0f56a258060f88f92bbcac98094212154755fdff8bb636df532a707bdca474ac1
    HEAD_REF master
    PATCHES
        disable-samples.patch
        isolate-xla-namespace.patch
)

vcpkg_list(SET options)
# Static linkage builds a static adapter that loads the shared ze_loader at runtime;
# this runtime prerequisite is intentionally not duplicated in a custom usage file.
if (VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    vcpkg_list(APPEND options "-DBUILD_STATIC=1")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${options}
        -DBUILD_L0_LOADER_SAMPLES=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Git=ON
)

vcpkg_cmake_install()
vcpkg_fixup_pkgconfig()
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
        "${SOURCE_PATH}/third_party/xla/LICENSE"
)
