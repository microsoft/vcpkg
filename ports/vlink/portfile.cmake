vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO thun-res/vlink
    REF "v${VERSION}"
    SHA512 756f5a5c20283d4a216f530edc92e1bc0a4abf7c1cff795dc2d0f981470b09fb42431b4c1817989a60c3fc6115152d9d45c21f14bea1165db22e170a3637e217
    HEAD_REF master
)

function(vlink_replace_bundled_thirdparty name find_pkg target)
    string(JOIN "" extra_cmake ${ARGN})
    set(tp_dir "${SOURCE_PATH}/thirdparty/${name}")
    file(REMOVE_RECURSE "${tp_dir}/include")
    string(REPLACE "-" "_" wrapper "vlink_thirdparty_${name}")
    file(WRITE "${tp_dir}/CMakeLists.txt"
        "find_package(${find_pkg} CONFIG REQUIRED)\n"
        "add_library(${wrapper} INTERFACE)\n"
        "add_library(thirdparty::${name} ALIAS ${wrapper})\n"
        "target_link_libraries(${wrapper} INTERFACE ${target})\n"
        "${extra_cmake}\n"
    )
endfunction()

function(vlink_replace_bundled_header_only name header_name)
    string(JOIN "" extra_cmake ${ARGN})
    set(tp_dir "${SOURCE_PATH}/thirdparty/${name}")
    file(REMOVE_RECURSE "${tp_dir}/include")
    string(REPLACE "-" "_" wrapper "vlink_thirdparty_${name}")
    string(TOUPPER "${wrapper}_INCLUDE_DIR" inc_var)
    file(WRITE "${tp_dir}/CMakeLists.txt"
        "find_path(${inc_var} \"${header_name}\" REQUIRED)\n"
        "add_library(${wrapper} INTERFACE)\n"
        "add_library(thirdparty::${name} ALIAS ${wrapper})\n"
        "target_include_directories(${wrapper} SYSTEM INTERFACE \"\${${inc_var}}\")\n"
        "${extra_cmake}\n"
    )
endfunction()

function(vlink_remove_bundled_thirdparty name)
    file(REMOVE_RECURSE "${SOURCE_PATH}/thirdparty/${name}")
    vcpkg_replace_string("${SOURCE_PATH}/CMakeLists.txt" "add_subdirectory(thirdparty/${name})" "")
endfunction()

set(VLINK_NEED_ARGPARSE OFF)
if("proxy" IN_LIST FEATURES OR "launcher" IN_LIST FEATURES OR "cli" IN_LIST FEATURES OR "webviz" IN_LIST FEATURES)
    set(VLINK_NEED_ARGPARSE ON)
endif()

set(VLINK_NEED_BITSERY OFF)
if("proxy" IN_LIST FEATURES OR "launcher" IN_LIST FEATURES)
    set(VLINK_NEED_BITSERY ON)
endif()

set(VLINK_NEED_EXPRTK OFF)
if("exprtk" IN_LIST FEATURES AND ("cli" IN_LIST FEATURES OR "webviz" IN_LIST FEATURES))
    set(VLINK_NEED_EXPRTK ON)
endif()

# Unvendor bundled header-only thirdparty libraries in favor of vcpkg ports.
# - thirdparty/lzav (7.2) is kept because vcpkg's lzav port (5.17) lacks lzav::lzav_compress_mref5/mref6.
# - thirdparty/websocketpp and thirdparty/asio (1.28.2) (when webviz is enabled) are kept because
#   VLink extends websocketpp with set_max_send_queue_size / set_max_send_buffer_size and
#   websocketpp 0.8.2 is incompatible with vcpkg's asio 1.38+ (removed io_service/expires_from_now).
vlink_remove_bundled_thirdparty(doctest)
vlink_remove_bundled_thirdparty(eigen3)

vlink_replace_bundled_thirdparty(json nlohmann_json nlohmann_json::nlohmann_json)
vlink_replace_bundled_thirdparty(robin-map tsl-robin-map tsl::robin_map)
vlink_replace_bundled_header_only(mcap "mcap/reader.hpp")

if("simd" IN_LIST FEATURES)
    vlink_replace_bundled_thirdparty(xsimd xsimd xsimd)
else()
    vlink_remove_bundled_thirdparty(xsimd)
endif()

if(VLINK_NEED_ARGPARSE)
    vlink_replace_bundled_thirdparty(argparse argparse argparse::argparse)
else()
    vlink_remove_bundled_thirdparty(argparse)
endif()

if(VLINK_NEED_BITSERY)
    vlink_replace_bundled_thirdparty(bitsery Bitsery Bitsery::bitsery)
else()
    vlink_remove_bundled_thirdparty(bitsery)
endif()

if("launcher" IN_LIST FEATURES)
    # Use tomlplusplus in header-only mode so it is not stripped from static export interfaces.
    vlink_replace_bundled_header_only(tomlplusplus "toml++/toml.hpp"
        "target_compile_definitions(vlink_thirdparty_tomlplusplus INTERFACE TOML_HEADER_ONLY=1)"
    )
else()
    vlink_remove_bundled_thirdparty(tomlplusplus)
endif()

if(VLINK_NEED_EXPRTK)
    vlink_replace_bundled_header_only(exprtk "exprtk.hpp"
        "target_compile_definitions(vlink_thirdparty_exprtk INTERFACE\n"
        "    exprtk_disable_comments\n"
        "    exprtk_disable_rtl_io\n"
        "    exprtk_disable_rtl_io_file\n"
        "    exprtk_disable_rtl_vecops\n"
        "    exprtk_disable_string_capabilities\n"
        "    exprtk_disable_break_continue\n"
        "    exprtk_disable_return_statement\n"
        "    exprtk_disable_caseinsensitivity\n"
        "    exprtk_disable_superscalar_unroll\n"
        ")"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/external/exprtk_api/exprtk_api.cc"
        "#include <exprtk/exprtk.hpp>"
        "#include <exprtk.hpp>"
    )
else()
    vlink_remove_bundled_thirdparty(exprtk)
endif()

if("webviz" IN_LIST FEATURES)
    vcpkg_replace_string(
        "${SOURCE_PATH}/thirdparty/asio/CMakeLists.txt"
        "target_include_directories(\${PROJECT_NAME} SYSTEM INTERFACE \${PROJECT_SOURCE_DIR}/include)"
        "target_include_directories(\${PROJECT_NAME} BEFORE INTERFACE \${PROJECT_SOURCE_DIR}/include)"
    )
else()
    vlink_remove_bundled_thirdparty(asio)
    vlink_remove_bundled_thirdparty(websocketpp)
endif()

if("mqtt" IN_LIST FEATURES AND VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/transports/mqtt/CMakeLists.txt"
        "eclipse-paho-mqtt-c::paho-mqtt3c(s?)"
        "eclipse-paho-mqtt-c::paho-mqtt3c\\1-static"
        REGEX
    )
endif()

# Cross-platform portability fixes for vcpkg CI triplets:
# 1) Apple Clang arm64: __has_builtin(__yield) is true without declaring __yield().
vcpkg_replace_string(
    "${SOURCE_PATH}/include/vlink/base/utils.h"
    "#if __has_builtin(__yield)"
    "#if __has_builtin(__yield) && !defined(__APPLE__)"
)
# 2) MSVC x86 (32-bit): guard 64-bit sizeof(Bytes)==128 static_assert with _M_IX86.
vcpkg_replace_string(
    "${SOURCE_PATH}/src/base/bytes.cc"
    "defined(__i386__)"
    "defined(__i386__) || defined(_M_IX86)"
)
# 3) MSVC Debug: foxglove_server.cc exceeds COFF section limit without /bigobj.
if("webviz" IN_LIST FEATURES AND VCPKG_TARGET_IS_WINDOWS)
    vcpkg_replace_string(
        "${SOURCE_PATH}/viz/webviz/foxglove/CMakeLists.txt"
        "target_compile_options(\${PROJECT_NAME} PRIVATE /wd4127)"
        "target_compile_options(\${PROJECT_NAME} PRIVATE /wd4127 /bigobj)"
    )
endif()
# 4) GCC static: propagate -Wl,--allow-multiple-definition from vlink-shm to consumers
#    (iceoryx_posh + iceoryx_posh_roudi duplicate iox::LoggingComponentPosh::C_NAME).
if("shm" IN_LIST FEATURES AND VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/transports/shm/CMakeLists.txt"
        "target_link_options(\${PROJECT_NAME} PRIVATE \"-Wl,--allow-multiple-definition\")"
        "target_link_options(\${PROJECT_NAME} PUBLIC \"-Wl,--allow-multiple-definition\")"
    )
endif()

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        c-api       ENABLE_C_API
        security    ENABLE_SECURITY
        sqlite      ENABLE_SQLITE
        zstd        ENABLE_ZSTD
        simd        ENABLE_SIMD
        proxy       ENABLE_PROXY
        launcher    ENABLE_LAUNCHER
        exprtk      ENABLE_EXPRTK
        webviz      ENABLE_WEBVIZ
        cli         ENABLE_CLI_INFO
        cli         ENABLE_CLI_BAG
        cli         ENABLE_CLI_EPROTO
        cli         ENABLE_CLI_EFBS
        cli         ENABLE_CLI_LIST
        cli         ENABLE_CLI_MONITOR
        cli         ENABLE_CLI_PARSE
        cli         ENABLE_CLI_CHECK
        cli         ENABLE_CLI_BENCH
        cli         ENABLE_CLI_TRIGGER
    INVERTED_FEATURES
        intra       SKIP_INTRA
        dds         SKIP_DDS
        ddsc        SKIP_DDSC
        shm         SKIP_SHM
        mqtt        SKIP_MQTT
)

set(EXTRA_OPTIONS "")
if("dds" IN_LIST FEATURES OR "proxy" IN_LIST FEATURES)
    list(APPEND EXTRA_OPTIONS -DCMAKE_DISABLE_FIND_PACKAGE_fastrtps=ON)
endif()
if("webviz" IN_LIST FEATURES)
    list(APPEND EXTRA_OPTIONS
        -DENABLE_WEBVIZ_FOXGLOVE=ON
        -DENABLE_WEBVIZ_RERUN=OFF
        "-DVLINK_FLATC_PROGRAM=${CURRENT_HOST_INSTALLED_DIR}/tools/flatbuffers/flatc${VCPKG_HOST_EXECUTABLE_SUFFIX}"
    )
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        ${EXTRA_OPTIONS}
        -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=OFF
        -DINSTALL_CONFIG_DIR=share/vlink
        -DENABLE_CPM=OFF
        -DENABLE_CPM_ALL=OFF
        -DENABLE_CCACHE_BUILD=OFF
        -DENABLE_DOC=OFF
        -DENABLE_PYTHON_API=OFF
        -DENABLE_VIEWER=OFF
        -DENABLE_SYMLINKS=OFF
        -DENABLE_COMPLETIONS=OFF
        -DENABLE_EXAMPLES=OFF
        -DENABLE_EXAMPLES_ALL=OFF
        -DENABLE_TEST=OFF
        -DENABLE_TEST_WARN=OFF
        -DENABLE_TEST_SANITIZE=OFF
        -DENABLE_TEST_COVERAGE=OFF
        -DSKIP_SHM2=ON
        -DSKIP_ZENOH=ON
        -DSKIP_DDSR=ON
        -DSKIP_SOMEIP=ON
        -DSKIP_VSOMEIP=ON
        -DSKIP_FDBUS=ON
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()

set(VLINK_CMAKE_PACKAGES vlink)
if("intra" IN_LIST FEATURES)
    list(APPEND VLINK_CMAKE_PACKAGES vlink-intra)
endif()
if("c-api" IN_LIST FEATURES)
    list(APPEND VLINK_CMAKE_PACKAGES vlink-c_api)
endif()
if("dds" IN_LIST FEATURES)
    list(APPEND VLINK_CMAKE_PACKAGES vlink-dds)
endif()
if("ddsc" IN_LIST FEATURES)
    list(APPEND VLINK_CMAKE_PACKAGES vlink-ddsc)
endif()
if("shm" IN_LIST FEATURES)
    list(APPEND VLINK_CMAKE_PACKAGES vlink-shm)
endif()
if("mqtt" IN_LIST FEATURES)
    list(APPEND VLINK_CMAKE_PACKAGES vlink-mqtt)
endif()
if("proxy" IN_LIST FEATURES)
    list(APPEND VLINK_CMAKE_PACKAGES vlink-proxy_api vlink-proxy_server)
endif()
if("launcher" IN_LIST FEATURES)
    list(APPEND VLINK_CMAKE_PACKAGES vlink-launcher_api vlink-launcher_server)
endif()
if(VLINK_NEED_EXPRTK)
    list(APPEND VLINK_CMAKE_PACKAGES vlink-exprtk_api)
endif()

foreach(pkg IN LISTS VLINK_CMAKE_PACKAGES)
    vcpkg_cmake_config_fixup(
        PACKAGE_NAME "${pkg}"
        CONFIG_PATH "lib/cmake/${pkg}"
        DO_NOT_DELETE_PARENT_CONFIG_PATH
    )
endforeach()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/lib/cmake"
    "${CURRENT_PACKAGES_DIR}/debug/lib/cmake"
)

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    set(vlink_core_deps "")
    if("sqlite" IN_LIST FEATURES)
        string(APPEND vlink_core_deps "  find_dependency(SQLite3)\n")
    endif()
    if("zstd" IN_LIST FEATURES)
        string(APPEND vlink_core_deps "  find_dependency(zstd CONFIG)\n")
    endif()
    if(vlink_core_deps)
        vcpkg_replace_string(
            "${CURRENT_PACKAGES_DIR}/share/vlink/vlink-config.cmake"
            "  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-targets.cmake\")"
            "  include(CMakeFindDependencyMacro)\n${vlink_core_deps}  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-targets.cmake\")"
        )
    endif()

    if("dds" IN_LIST FEATURES)
        vcpkg_replace_string(
            "${CURRENT_PACKAGES_DIR}/share/vlink-dds/vlink-dds-config.cmake"
            "  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-dds-targets.cmake\")"
            "  include(CMakeFindDependencyMacro)\n  find_dependency(fastdds CONFIG)\n  find_dependency(fastcdr CONFIG)\n  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-dds-targets.cmake\")"
        )
    endif()
    if("ddsc" IN_LIST FEATURES)
        vcpkg_replace_string(
            "${CURRENT_PACKAGES_DIR}/share/vlink-ddsc/vlink-ddsc-config.cmake"
            "  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-ddsc-targets.cmake\")"
            "  include(CMakeFindDependencyMacro)\n  find_dependency(CycloneDDS CONFIG)\n  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-ddsc-targets.cmake\")"
        )
    endif()
    if("shm" IN_LIST FEATURES)
        vcpkg_replace_string(
            "${CURRENT_PACKAGES_DIR}/share/vlink-shm/vlink-shm-config.cmake"
            "  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-shm-targets.cmake\")"
            "  include(CMakeFindDependencyMacro)\n  find_dependency(iceoryx_posh CONFIG)\n  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-shm-targets.cmake\")"
        )
    endif()
    if("mqtt" IN_LIST FEATURES)
        vcpkg_replace_string(
            "${CURRENT_PACKAGES_DIR}/share/vlink-mqtt/vlink-mqtt-config.cmake"
            "  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-mqtt-targets.cmake\")"
            "  include(CMakeFindDependencyMacro)\n  find_dependency(OpenSSL)\n  find_dependency(eclipse-paho-mqtt-c CONFIG)\n  include(\"\${CMAKE_CURRENT_LIST_DIR}/vlink-mqtt-targets.cmake\")"
        )
    endif()
endif()

set(VLINK_TOOLS "")
if("cli" IN_LIST FEATURES)
    list(APPEND VLINK_TOOLS
        vlink-bag
        vlink-bench
        vlink-check
        vlink-efbs
        vlink-eproto
        vlink-info
        vlink-list
        vlink-monitor
        vlink-parse
        vlink-trigger
    )
endif()
if("proxy" IN_LIST FEATURES)
    list(APPEND VLINK_TOOLS vlink-proxy)
endif()
if("launcher" IN_LIST FEATURES)
    list(APPEND VLINK_TOOLS vlink-launcher)
endif()
if("webviz" IN_LIST FEATURES)
    list(APPEND VLINK_TOOLS vlink-foxglove vlink-bag2mcap)
endif()

if(VLINK_TOOLS)
    vcpkg_copy_tools(TOOL_NAMES ${VLINK_TOOLS} AUTO_CLEAN)
endif()

file(REMOVE
    "${CURRENT_PACKAGES_DIR}/bin/vlink-setup.bat"
    "${CURRENT_PACKAGES_DIR}/debug/bin/vlink-setup.bat"
    "${CURRENT_PACKAGES_DIR}/share/vlink/vlink-setup.sh"
    "${CURRENT_PACKAGES_DIR}/share/vlink/vlink-options.txt"
    "${CURRENT_PACKAGES_DIR}/share/vlink/CHANGELOG.md"
)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/share/licenses"
    "${CURRENT_PACKAGES_DIR}/share/vlink/licenses"
)

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static" OR NOT VCPKG_TARGET_IS_WINDOWS)
    file(REMOVE_RECURSE
        "${CURRENT_PACKAGES_DIR}/bin"
        "${CURRENT_PACKAGES_DIR}/debug/bin"
    )
endif()

set(VLINK_COPYRIGHT_FILES
    "${SOURCE_PATH}/LICENSE"
    "${SOURCE_PATH}/thirdparty/lzav/LICENSE"
)
if("webviz" IN_LIST FEATURES)
    list(APPEND VLINK_COPYRIGHT_FILES
        "${SOURCE_PATH}/thirdparty/asio/LICENSE_1_0.txt"
        "${SOURCE_PATH}/thirdparty/websocketpp/COPYING"
    )
endif()

vcpkg_install_copyright(FILE_LIST ${VLINK_COPYRIGHT_FILES})
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
