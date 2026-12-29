cmake_minimum_required(VERSION 3.16)

if(NOT DEFINED ZSV_VERSION OR ZSV_VERSION STREQUAL "")
    message(FATAL_ERROR "ZSV_VERSION must be provided (e.g. -DZSV_VERSION=1.4.4)")
endif()

project(zsv
    VERSION "${ZSV_VERSION}"
    DESCRIPTION "World's fastest (SIMD) CSV parser"
    LANGUAGES C
)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

option(ZSV_EXTRAS "Build zsv with extra features" OFF)
option(ZSV_NO_ONLY_CRLF "Disable the --only-crlf parsing option" OFF)
option(ZSV_DEFAULT_PARSER_FAST "Use the fast parser by default" OFF)
option(ZSV_NO_UTF8_CHECK "Disable UTF-8 checking support" ON)

# Generate include/zsv.h from include/zsv.h.in
file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/include")
file(READ "${CMAKE_CURRENT_LIST_DIR}/include/zsv.h.in" ZSV_HEADER_TEMPLATE)
if(ZSV_EXTRAS)
    string(REPLACE
        "__ZSV_EXTRAS__DEFINE__"
        "#ifndef ZSV_EXTRAS\n#define ZSV_EXTRAS\n#endif"
        ZSV_GENERATED_HEADER "${ZSV_HEADER_TEMPLATE}"
    )
else()
    string(REPLACE "__ZSV_EXTRAS__DEFINE__" "" ZSV_GENERATED_HEADER "${ZSV_HEADER_TEMPLATE}")
endif()
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/include/zsv.h" "${ZSV_GENERATED_HEADER}")

# Library target (respects CMake's standard BUILD_SHARED_LIBS; src/zsv.c #includes src/zsv_internal.c)
add_library(zsv "${CMAKE_CURRENT_LIST_DIR}/src/zsv.c")
add_library(zsv::zsv ALIAS zsv)

target_compile_features(zsv PUBLIC c_std_11)

set_target_properties(zsv PROPERTIES
    C_STANDARD 11
    C_STANDARD_REQUIRED ON
    C_EXTENSIONS ON
    POSITION_INDEPENDENT_CODE ON
)

target_include_directories(zsv
    PUBLIC
        "$<BUILD_INTERFACE:${CMAKE_CURRENT_BINARY_DIR}/include>"
        "$<BUILD_INTERFACE:${CMAKE_CURRENT_LIST_DIR}/include>"
        "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>"
    PRIVATE
        "${CMAKE_CURRENT_LIST_DIR}/src"
)

target_compile_definitions(zsv PRIVATE
    ZSV_VERSION="${ZSV_VERSION}"
    _GNU_SOURCE
    $<$<BOOL:${MSVC}>:_CRT_SECURE_NO_WARNINGS;_CRT_NONSTDC_NO_DEPRECATE>
    $<$<BOOL:${MINGW}>:__USE_MINGW_ANSI_STDIO=1;_ISOC99_SOURCE>
)

if(BUILD_SHARED_LIBS)
    target_compile_definitions(zsv PRIVATE ZSV_BUILD_SHARED)
    set_target_properties(zsv PROPERTIES
        VERSION "${ZSV_VERSION}"
        C_VISIBILITY_PRESET hidden
    )
    if(NOT WIN32)
        set_target_properties(zsv PROPERTIES SOVERSION "${PROJECT_VERSION_MAJOR}")
    endif()
endif()

if(ZSV_EXTRAS)
    target_compile_definitions(zsv PUBLIC ZSV_EXTRAS)
endif()
if(ZSV_DEFAULT_PARSER_FAST)
    target_compile_definitions(zsv PRIVATE ZSV_DEFAULT_PARSER_FAST)
endif()
if(ZSV_NO_ONLY_CRLF)
    target_compile_definitions(zsv PRIVATE ZSV_NO_ONLY_CRLF)
endif()
if(ZSV_NO_UTF8_CHECK)
    target_compile_definitions(zsv PRIVATE NO_UTF8_CHECK)
endif()

target_compile_options(zsv PRIVATE
    $<$<C_COMPILER_ID:GNU,Clang,AppleClang>:-fsigned-char>
    $<$<C_COMPILER_ID:GNU,Clang,AppleClang>:-Wshadow>
    $<$<C_COMPILER_ID:GNU,Clang,AppleClang>:-Wall>
    $<$<C_COMPILER_ID:GNU,Clang,AppleClang>:-Wextra>
    $<$<C_COMPILER_ID:GNU,Clang,AppleClang>:-Wno-missing-braces>
    $<$<C_COMPILER_ID:GNU,Clang,AppleClang>:-pedantic>
    $<$<C_COMPILER_ID:Clang,AppleClang>:-Wno-gnu-statement-expression>
)

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/zsv.pc.in"
    "${CMAKE_CURRENT_BINARY_DIR}/zsv.pc"
    @ONLY
)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/zsv.pc"
    DESTINATION "${CMAKE_INSTALL_LIBDIR}/pkgconfig"
)

# --- Installation ---

install(TARGETS zsv
    EXPORT zsv-targets
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(DIRECTORY "${CMAKE_CURRENT_LIST_DIR}/include/"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
    FILES_MATCHING
        PATTERN "*.h"
        PATTERN "zsv.h.in" EXCLUDE
)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/include/zsv.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
)

install(EXPORT zsv-targets
    FILE zsv-targets.cmake
    NAMESPACE zsv::
    DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/zsv"
)

configure_package_config_file(
    "${CMAKE_CURRENT_LIST_DIR}/zsv-config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/zsv-config.cmake"
    INSTALL_DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/zsv"
)
write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/zsv-config-version.cmake"
    VERSION "${PROJECT_VERSION}"
    COMPATIBILITY SameMajorVersion
)
install(FILES
    "${CMAKE_CURRENT_BINARY_DIR}/zsv-config.cmake"
    "${CMAKE_CURRENT_BINARY_DIR}/zsv-config-version.cmake"
    DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/zsv"
)
