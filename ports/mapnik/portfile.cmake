# test application for this port: https://github.com/mathisloge/mapnik-vcpkg-test

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mapnik/mapnik
    REF "v${VERSION}"
    SHA512 e37ea42a384ef7a7d53e139380e8ea69975f5e76506472df6ff3f34e024d42c843fb11202af4e9a1fdb29184a581252db263345788707243860088536b137fa8
    HEAD_REF master
    PATCHES
        tiles.patch
        mapnik-index.patch
        combined-static-plugins.patch
        tiles-static-registration.patch
        avif-pkgconfig.patch
        static-tiles-deps.patch
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        "jpeg"                      USE_JPEG
        "png"                       USE_PNG
        "tiff"                      USE_TIFF
        "webp"                      USE_WEBP
        "libxml2"                   USE_LIBXML2
        "cairo"                     USE_CAIRO
        "proj"                      USE_PROJ
        "grid-renderer"             USE_GRID_RENDERER
        "svg-renderer"              USE_SVG_RENDERER
        "input-csv"                 USE_PLUGIN_INPUT_CSV
        "input-gdal-ogr"            USE_PLUGIN_INPUT_GDAL_OGR
        "input-geobuf"              USE_PLUGIN_INPUT_GEOBUF
        "input-geojson"             USE_PLUGIN_INPUT_GEOJSON
        "input-postgis-pgraster"    USE_PLUGIN_INPUT_POSTGIS_PGRASTER
        "input-raster"              USE_PLUGIN_INPUT_RASTER
        "input-shape"               USE_PLUGIN_INPUT_SHAPE
        "input-sqlite"              USE_PLUGIN_INPUT_SQLITE
        "input-topojson"            USE_PLUGIN_INPUT_TOPOJSON
        "input-tiles"               USE_PLUGIN_INPUT_TILES
        "input-tiles-ssl"           USE_PLUGIN_INPUT_TILES_SSL
        "viewer"                    BUILD_DEMO_VIEWER
        "utility-geometry-to-wkb"   BUILD_UTILITY_GEOMETRY_TO_WKB
        "utility-mapnik-index"      BUILD_UTILITY_MAPNIK_INDEX
        "utility-mapnik-render"     BUILD_UTILITY_MAPNIK_RENDER
        "utility-ogrindex"          BUILD_UTILITY_OGRINDEX
        "utility-pgsql2sqlite"      BUILD_UTILITY_PGSQL2SQLITE
        "utility-shapeindex"        BUILD_UTILITY_SHAPEINDEX
        "utility-svg2png"           BUILD_UTILITY_SVG2PNG
)

if("input-tiles" IN_LIST FEATURES)
    vcpkg_from_github(
        OUT_SOURCE_PATH VECTOR_TILE_SOURCE_PATH
        REPO mapnik/mapnik-vector-tile
        REF 5a0cfbb6b909ae945f4a9e40777772a2b1c8fe9b
        SHA512 c637f323daadb4af9071e2b88cb9d14a4b21568e19081687da204eb342efa09c67148ddcbf0d6c9ddc419049a7a2436b3b812603a3d9a3bb7ed390c81f6484f2
        HEAD_REF master
    )
    file(REMOVE_RECURSE "${SOURCE_PATH}/deps/mapbox/mapnik-vector-tile")
    file(RENAME "${VECTOR_TILE_SOURCE_PATH}" "${SOURCE_PATH}/deps/mapbox/mapnik-vector-tile")
endif()

string(COMPARE EQUAL "${VCPKG_CRT_LINKAGE}" "dynamic" BUILD_SHARED_CRT)
vcpkg_find_acquire_program(PKGCONFIG)

if(VCPKG_TARGET_IS_ANDROID AND "viewer" IN_LIST FEATURES)
    if(NOT ANDROID_SDK_ROOT)
        set(ANDROID_SDK_ROOT "$ENV{ANDROID_SDK_ROOT}")
    endif()
    if(NOT ANDROID_SDK_ROOT)
        set(ANDROID_SDK_ROOT "$ENV{ANDROID_HOME}")
    endif()
    if(NOT ANDROID_SDK_ROOT)
        message(FATAL_ERROR "The viewer feature requires ANDROID_HOME or ANDROID_SDK_ROOT on Android.")
    endif()
    list(APPEND FEATURE_OPTIONS "-DANDROID_SDK_ROOT=${ANDROID_SDK_ROOT}")
    list(APPEND FEATURE_OPTIONS "-DQT_NO_GLOBAL_APK_TARGET_PART_OF_ALL=ON")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DBUILD_SHARED_CRT=${BUILD_SHARED_CRT}
        -DINSTALL_DEPENDENCIES=OFF
        -DBUILD_TESTING=OFF
        -DBUILD_BENCHMARK=OFF
        -DBUILD_DEMO_CPP=OFF
        -DUSE_EXTERNAL_MAPBOX_GEOMETRY=ON
        -DUSE_EXTERNAL_MAPBOX_POLYLABEL=ON
        -DUSE_EXTERNAL_MAPBOX_PROTOZERO=ON
        -DUSE_EXTERNAL_MAPBOX_VARIANT=ON
        -DBOOST_REGEX_HAS_ICU=ON
        -DMAPNIK_CMAKE_DIR=share/mapnik/cmake
        -DFONTS_INSTALL_DIR=share/mapnik/fonts
        -DMAPNIK_PKGCONF_DIR=lib/pkgconfig
        "-DCMAKE_DEBUG_POSTFIX="
        "-DPKG_CONFIG_EXECUTABLE=${PKGCONFIG}"
)

vcpkg_cmake_install()
# copy plugins into tool path, if any plugin is installed
if(IS_DIRECTORY "${CURRENT_PACKAGES_DIR}/bin/plugins")
    file(COPY "${CURRENT_PACKAGES_DIR}/bin/plugins" DESTINATION "${CURRENT_PACKAGES_DIR}/tools/${PORT}")
endif()
vcpkg_copy_pdbs()

set(_tool_names "")
if("viewer" IN_LIST FEATURES)
    if(VCPKG_TARGET_IS_ANDROID)
        # Qt builds an Android application as a module, not as a standalone tool.
        file(MAKE_DIRECTORY "${CURRENT_PACKAGES_DIR}/share/${PORT}")
        file(RENAME "${CURRENT_PACKAGES_DIR}/bin/viewer.ini" "${CURRENT_PACKAGES_DIR}/share/${PORT}/viewer.ini")
        file(GLOB viewer_modules "${CURRENT_PACKAGES_DIR}/lib/libmapnik-viewer*.so")
        if(NOT viewer_modules)
            message(FATAL_ERROR "The Android viewer module was not installed in lib.")
        endif()
    else()
        # Move the ini file to reference the plugins correctly.
        file(MAKE_DIRECTORY "${CURRENT_PACKAGES_DIR}/tools/${PORT}")
        file(RENAME "${CURRENT_PACKAGES_DIR}/bin/viewer.ini" "${CURRENT_PACKAGES_DIR}/tools/${PORT}/viewer.ini")
        list(APPEND _tool_names mapnik-viewer)
    endif()
    file(REMOVE "${CURRENT_PACKAGES_DIR}/debug/bin/viewer.ini")
endif()

if("utility-geometry-to-wkb" IN_LIST FEATURES)
    list(APPEND _tool_names geometry_to_wkb)
endif()

if("utility-mapnik-index" IN_LIST FEATURES)
    list(APPEND _tool_names mapnik-index)
endif()
if("utility-mapnik-render" IN_LIST FEATURES)
    list(APPEND _tool_names mapnik-render)
endif()
if("utility-ogrindex" IN_LIST FEATURES)
    # build is currently not supported
    # vcpkg_copy_tools(TOOL_NAMES ogrindex AUTO_CLEAN)
endif()
if("utility-pgsql2sqlite" IN_LIST FEATURES)
    list(APPEND _tool_names pgsql2sqlite)
endif()
if("utility-shapeindex" IN_LIST FEATURES)
    list(APPEND _tool_names shapeindex)
endif()
if("utility-svg2png" IN_LIST FEATURES)
    list(APPEND _tool_names svg2png)
endif()
if(_tool_names)
    vcpkg_copy_tools(TOOL_NAMES ${_tool_names} AUTO_CLEAN)
endif()
if(VCPKG_TARGET_IS_ANDROID AND "viewer" IN_LIST FEATURES)
    vcpkg_clean_executables_in_bin(FILE_NAMES mapnik-viewer)
endif()
vcpkg_cmake_config_fixup(CONFIG_PATH share/mapnik/cmake)
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/bin")
endif()

file(WRITE "${CURRENT_PACKAGES_DIR}/share/mapnik/mapnikPlugins-debug.cmake" "set(MAPNIK_PLUGINS_DIR_DEBUG \"\${PACKAGE_PREFIX_DIR}/debug/bin/mapnik/input\" CACHE STRING \"\")")

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

set(extra_copyrights)
if("input-tiles" IN_LIST FEATURES)
    list(APPEND extra_copyrights "${SOURCE_PATH}/deps/mapbox/mapnik-vector-tile/LICENSE")
endif()

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/COPYING"
        "${SOURCE_PATH}/fonts/dejavu-fonts-ttf-2.37/LICENSE"
        "${SOURCE_PATH}/deps/agg/copying"
        ${extra_copyrights}
)
