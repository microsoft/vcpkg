vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Chlumsky/msdf-atlas-gen
    REF "v${VERSION}"
    SHA512 97e921f9f3f64d9a7e7c4b525f9368213cebd1f7e00f1d8c5b5075acb93be854fff498e5b627f10d0a35c36b0e1b26073bdfdd56a239234f5043ca49fc497181
    HEAD_REF master
    PATCHES
        external-artery-font.patch
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        standalone MSDF_ATLAS_BUILD_STANDALONE
    INVERTED_FEATURES
        artery MSDF_ATLAS_NO_ARTERY_FONT
)

if(VCPKG_CRT_LINKAGE STREQUAL "dynamic")
    set(MSDF_ATLAS_DYNAMIC_RUNTIME ON)
else()
    set(MSDF_ATLAS_DYNAMIC_RUNTIME OFF)
endif()

message(STATUS "=== ARTERY FONT FILES ===")

file(GLOB_RECURSE ARTERY_FILES
    "${CURRENT_INSTALLED_DIR}/share/*artery*"
)

foreach(FILE IN LISTS ARTERY_FILES)
    message(STATUS "ARTERY: ${FILE}")
endforeach()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DMSDF_ATLAS_USE_VCPKG=OFF
        -DMSDF_ATLAS_MSDFGEN_EXTERNAL=ON
        -DMSDF_ATLAS_INSTALL=ON
        -DMSDF_ATLAS_DYNAMIC_RUNTIME=${MSDF_ATLAS_DYNAMIC_RUNTIME}
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(
    CONFIG_PATH lib/cmake/msdf-atlas-gen
)

if("standalone" IN_LIST FEATURES)
    vcpkg_copy_tools(
        TOOL_NAMES msdf-atlas-gen
        AUTO_CLEAN
    )
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/share/msdf-atlas-gen/msdf-atlas-gen-config.cmake"
         "\${VCPKG_IMPORT_PREFIX}/bin/msdf-atlas-gen"
         "\${VCPKG_IMPORT_PREFIX}/tools/${PORT}/msdf-atlas-gen")
endif()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
)

vcpkg_install_copyright(
    FILE_LIST "${SOURCE_PATH}/LICENSE.txt"
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage"
     DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
