vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO syoyo/tinyobjloader
    REF "v${VERSION}"
    SHA512 32b57d438fa682a7414c1b8c9497185de2705a8d28d4819b619c88999afa9442a3abb0da99eabc79418181f665aa8f0e6db2d5a3c49441002c80a85211ca8218
    HEAD_REF release
)

# Disable the embedded fast_float for the library and header-implementation consumers.
vcpkg_replace_string("${SOURCE_PATH}/tiny_obj_loader.h"
    "#ifndef TINYOBJLOADER_DISABLE_FAST_FLOAT\n\n// Standard headers needed by the embedded fast_float."
    "#ifndef TINYOBJLOADER_DISABLE_FAST_FLOAT\n#define TINYOBJLOADER_DISABLE_FAST_FLOAT\n#endif\n#ifndef TINYOBJLOADER_DISABLE_FAST_FLOAT\n\n// Standard headers needed by the embedded fast_float."
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        double TINYOBJLOADER_USE_DOUBLE
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DCMAKE_INSTALL_DOCDIR:STRING=share/tinyobjloader
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/tinyobjloader/cmake)
vcpkg_fixup_pkgconfig()
vcpkg_copy_pdbs()

if("double" IN_LIST FEATURES)
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/tiny_obj_loader.h" "#ifdef TINYOBJLOADER_USE_DOUBLE" "#if 1")
else()
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/tiny_obj_loader.h" "#ifdef TINYOBJLOADER_USE_DOUBLE" "#if 0")
endif()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/lib/tinyobjloader"
    "${CURRENT_PACKAGES_DIR}/debug/lib/tinyobjloader"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")