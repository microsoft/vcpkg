vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO vsg-dev/vsgXchange
    REF "v${VERSION}"
    SHA512 78c5546eae287725626114099c205e4ce43a981cdc86279929f4eda073ceacd823b6735a821e4fa11fe8651907a07278cc64e002b27cb293e10b362b46dc3210
    HEAD_REF master
    PATCHES
        find-meshoptimizer.patch
        unbundle-stb-and-isolate-symbols.patch
)

file(REMOVE
    "${SOURCE_PATH}/src/stbi/stb_image.h"
    "${SOURCE_PATH}/src/stbi/stb_image_write.h"
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        assimp   vsgXchange_assimp
        assimp   VCPKG_LOCK_FIND_PACKAGE_assimp
        curl     vsgXchange_curl
        curl     VCPKG_LOCK_FIND_PACKAGE_CURL
        freetype vsgXchange_freetype
        freetype VCPKG_LOCK_FIND_PACKAGE_Freetype
        gdal     vsgXchange_GDAL
        gdal     VCPKG_LOCK_FIND_PACKAGE_GDAL
        openexr  vsgXchange_openexr
        openexr  VCPKG_LOCK_FIND_PACKAGE_OpenEXR
        ktx      vsgXchange_ktx
        ktx      VCPKG_LOCK_FIND_PACKAGE_Ktx
        meshoptimizer vsgXchange_meshoptimizer
        meshoptimizer VCPKG_LOCK_FIND_PACKAGE_meshoptimizer
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DVCPKG_LOCK_FIND_PACKAGE_Doxygen=OFF
        -DVCPKG_LOCK_FIND_PACKAGE_osg2vsg=OFF
        -DVCPKG_LOCK_FIND_PACKAGE_draco=OFF
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(CONFIG_PATH "lib/cmake/vsgXchange")

vcpkg_copy_tools(TOOL_NAMES vsgconv AUTO_CLEAN)
vcpkg_clean_executables_in_bin(FILE_NAMES vsgconvd)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
        "${SOURCE_PATH}/src/dds/tinyddsloader.h"
    COMMENT "vsgXchange bundles tinyddsloader (src/dds/tinyddsloader.h), which is Copyright (c) 2019 benikabocha and distributed under the MIT License (https://opensource.org/licenses/MIT). The bundled header does not include the full license text."
)
