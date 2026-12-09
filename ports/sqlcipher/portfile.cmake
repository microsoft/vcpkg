vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO sqlcipher/sqlcipher
    REF "v${VERSION}"
    SHA512 e86d32884b4cb9bd6098dd0937ae09b8f8ed180efd632e0895286104a19cba981ae9320e94360820a4008f72d8c00753eaa5f4776a8723e2bc7292fa4f2d8f63
    HEAD_REF master
)

vcpkg_check_features(OUT_FEATURE_OPTIONS feature_options
    FEATURES
        fts5 WITH_FTS5
        geopoly WITH_GEOPOLY
        json1 WITH_JSON1
        tool SQLCIPHER_BUILD_TOOL
)

# Generate the amalgamation with host tools. The target library itself is
# built with the vcpkg CMake toolchain below.
set(generator_flags "-DSQLITE_HAS_CODEC -DSQLITE_TEMP_STORE=2 -DSQLITE_ENABLE_RTREE")
if("fts5" IN_LIST FEATURES)
    string(APPEND generator_flags " -DSQLITE_ENABLE_FTS5")
endif()
if("geopoly" IN_LIST FEATURES)
    string(APPEND generator_flags " -DSQLITE_ENABLE_GEOPOLY")
endif()
set(generator_targets sqlite3.c)
if("tool" IN_LIST FEATURES)
    list(APPEND generator_targets shell.c)
endif()

if(CMAKE_HOST_WIN32)
    # Makefile.msc builds and runs native code generators, including jimsh0.
    find_program(NMAKE nmake REQUIRED)
    string(TOLOWER "${NMAKE}" nmake_path)
    set(generator_command "${NMAKE}")
    if(nmake_path MATCHES "/host(x86|x64|arm64)/(x86|x64|arm64|arm)/nmake\\.exe$")
        set(host_arch "${CMAKE_MATCH_1}")
        set(compiler_arch "${CMAKE_MATCH_2}")
        if(NOT host_arch STREQUAL compiler_arch)
            # Switch to the host MSVC environment only in the child process.
            # The target environment is preserved for vcpkg_cmake_configure.
            set(generator_command "$ENV{ComSpec}" /d /c call
                "${CMAKE_CURRENT_LIST_DIR}/generate-amalgamation.bat" "${host_arch}")
        endif()
    endif()
    vcpkg_execute_required_process(
        COMMAND ${generator_command} /NOLOGO /A /F Makefile.msc
            "EXT_FEATURE_FLAGS=${generator_flags}"
            ${generator_targets}
        WORKING_DIRECTORY "${SOURCE_PATH}"
        LOGNAME generate-amalgamation-${TARGET_TRIPLET}
    )
else()
    find_program(MAKE NAMES gmake make REQUIRED)
    set(generator_dir "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-amalgamation")
    file(REMOVE_RECURSE "${generator_dir}")
    file(MAKE_DIRECTORY "${generator_dir}")

    # Only host-side code generators run here. Do not use target compiler
    # flags or link against target OpenSSL during this configure step.
    vcpkg_execute_required_process(
        COMMAND "${CMAKE_COMMAND}" -E env
            "CC=cc" "CFLAGS=" "CPPFLAGS=" "LDFLAGS=" "LIBS="
            sh "${SOURCE_PATH}/configure"
            --disable-tcl --disable-readline --disable-editline
            --with-tempstore=yes
        WORKING_DIRECTORY "${generator_dir}"
        LOGNAME configure-amalgamation-${TARGET_TRIPLET}
    )
    vcpkg_execute_required_process(
        COMMAND "${MAKE}" "OPTS=${generator_flags}" ${generator_targets}
        WORKING_DIRECTORY "${generator_dir}"
        LOGNAME generate-amalgamation-${TARGET_TRIPLET}
    )
    file(COPY "${generator_dir}/sqlite3.c" "${generator_dir}/sqlite3.h"
        "${generator_dir}/sqlite3ext.h" DESTINATION "${SOURCE_PATH}")
    if("tool" IN_LIST FEATURES)
        file(COPY "${generator_dir}/shell.c" DESTINATION "${SOURCE_PATH}")
    endif()
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt"
    "${CMAKE_CURRENT_LIST_DIR}/sqlcipher.pc.in" DESTINATION "${SOURCE_PATH}")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${feature_options}
        "-DSQLCIPHER_VERSION=${VERSION}"
    OPTIONS_DEBUG
        -DSQLCIPHER_BUILD_TOOL=OFF
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME sqlcipher CONFIG_PATH share/sqlcipher)

configure_file("${CMAKE_CURRENT_LIST_DIR}/sqlcipher-config.in.cmake"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/sqlcipher-config.cmake" @ONLY)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share")
if("tool" IN_LIST FEATURES)
    if(VCPKG_TARGET_IS_WINDOWS)
        set(executable_suffix ".exe")
    else()
        set(executable_suffix "")
    endif()
    file(RENAME "${CURRENT_PACKAGES_DIR}/tools/${PORT}/sqlcipher-bin${executable_suffix}"
        "${CURRENT_PACKAGES_DIR}/tools/${PORT}/sqlcipher${executable_suffix}")
    vcpkg_copy_tool_dependencies("${CURRENT_PACKAGES_DIR}/tools/${PORT}")
endif()

vcpkg_copy_pdbs()
vcpkg_fixup_pkgconfig()
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
