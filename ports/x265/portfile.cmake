vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Multicorewareinc/x265
    # master, contains ENABLE_MULTILIB (Multicorewareinc/x265#955); not released yet
    REF f2ba2bcc009d99c8e2ee5a7d73f0190728cd47db
    SHA512 0cc690dcbf3dca224533bab273df15f3dc3bd5f273f981a18a1c1f3c8f3ec2b98029b4cac9782a3a9934279b2a17c3ae6a9e0874495c169d26de0c7b3a976c40
    HEAD_REF master
    PATCHES
        disable-install-pdb.patch
        version.patch
        linkage.diff
        pkgconfig.diff
        neon.diff
        advapi32.patch # Required since v4.2 as it is now using RegOpenKeyExA, RegQueryValueExA & RegCloseKey
)

vcpkg_check_features(OUT_FEATURE_OPTIONS OPTIONS
    FEATURES
        tool      ENABLE_CLI
        multilib  ENABLE_MULTILIB
)

if(VCPKG_TARGET_ARCHITECTURE STREQUAL "x86" OR VCPKG_TARGET_ARCHITECTURE STREQUAL "x64")
    vcpkg_find_acquire_program(NASM)
    list(APPEND OPTIONS "-DNASM_EXECUTABLE=${NASM}")
    if(VCPKG_LIBRARY_LINKAGE STREQUAL "static" AND NOT VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_OSX)
        # x265 doesn't create sufficient PIC for asm, breaking usage
        # in shared libs, e.g. the libheif gdk pixbuf plugin.
        # Users can override this in custom triplets.
        list(APPEND OPTIONS "-DENABLE_ASSEMBLY=OFF")
    endif()
elseif(VCPKG_TARGET_IS_WINDOWS)
    list(APPEND OPTIONS "-DENABLE_ASSEMBLY=OFF")
endif()

string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "dynamic" ENABLE_SHARED)

if("multilib" IN_LIST FEATURES)
    # The 10-bit and 12-bit sub-builds re-run the vcpkg toolchain. Upstream's
    # source/cmake/multilib.cmake forwards the generator, the compilers, the
    # effective compiler flags (CMAKE_C_FLAGS & friends) and the x265 build
    # options; only the settings the vcpkg toolchain file needs have to be
    # passed through MULTILIB_CMAKE_ARGS.
    #
    # The arguments must not be quoted: vcpkg writes the configure command line
    # into build.ninja without escaping, so a quote inside a value would split
    # the argument. MULTILIB_CMAKE_ARGS itself is split on whitespace by the
    # nested configure, so no value may contain whitespace either.
    # Linker flags are not forwarded: the sub-builds only produce archives.
    if(NOT DEFINED VCPKG_CHAINLOAD_TOOLCHAIN_FILE)
        z_vcpkg_select_default_vcpkg_chainload_toolchain()
    endif()
    set(_multilib_args
        "-DVCPKG_TARGET_TRIPLET=${TARGET_TRIPLET}"
        "-DVCPKG_CHAINLOAD_TOOLCHAIN_FILE=${VCPKG_CHAINLOAD_TOOLCHAIN_FILE}"
        "-DVCPKG_CRT_LINKAGE=${VCPKG_CRT_LINKAGE}"
        "-DVCPKG_PLATFORM_TOOLSET=${VCPKG_PLATFORM_TOOLSET}"
        "-DVCPKG_SET_CHARSET_FLAG=ON"
        "-DVCPKG_APPLOCAL_DEPS=OFF"
        "-DVCPKG_MANIFEST_INSTALL=OFF"
        "-D_VCPKG_INSTALLED_DIR=${_VCPKG_INSTALLED_DIR}"
    )
    # vcpkg passes the Apple SDK and the deployment target on the configure
    # command line instead of through the toolchain file, and upstream only
    # forwards CMAKE_OSX_ARCHITECTURES. Without these the bit-depth sub-builds
    # would use the default SDK, e.g. device objects for an iOS simulator
    # triplet, and the merged archive could not be linked.
    foreach(_apple_var IN ITEMS OSX_SYSROOT OSX_DEPLOYMENT_TARGET)
        if(DEFINED VCPKG_${_apple_var})
            list(APPEND _multilib_args "-DCMAKE_${_apple_var}=${VCPKG_${_apple_var}}")
        endif()
    endforeach()
    if(NOT VCPKG_TARGET_ARCHITECTURE MATCHES ";")
        # A list value would end up as two arguments of the nested configure
        list(APPEND _multilib_args "-DVCPKG_TARGET_ARCHITECTURE=${VCPKG_TARGET_ARCHITECTURE}")
    endif()
    if(DEFINED VCPKG_CMAKE_CONFIGURE_OPTIONS)
        list(APPEND _multilib_args ${VCPKG_CMAKE_CONFIGURE_OPTIONS})
    endif()
    foreach(_arg IN LISTS _multilib_args)
        if(_arg MATCHES "[ \t\"]")
            message(FATAL_ERROR "x265[multilib] cannot forward '${_arg}' to the bit-depth sub-builds: "
                "MULTILIB_CMAKE_ARGS is split on whitespace and vcpkg does not escape quotes in the configure command line. "
                "Please use a vcpkg installation and a triplet without spaces in their paths and options.")
        endif()
    endforeach()
    list(JOIN _multilib_args " " _multilib_args)
    list(APPEND OPTIONS "-DMULTILIB_CMAKE_ARGS=${_multilib_args}")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/source"
    OPTIONS
        ${OPTIONS}
        -DENABLE_SHARED=${ENABLE_SHARED}
        -DENABLE_PIC=ON
        -DENABLE_LIBNUMA=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_VLD=ON
        "-DVERSION=${VERSION}"
    OPTIONS_DEBUG
        -DENABLE_CLI=OFF
    MAYBE_UNUSED_VARIABLES
        ENABLE_LIBNUMA
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_fixup_pkgconfig()

if("tool" IN_LIST FEATURES)
    vcpkg_copy_tools(TOOL_NAMES x265 AUTO_CLEAN)
endif()

if(VCPKG_TARGET_IS_WINDOWS AND VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/x265.h" "#ifdef X265_API_IMPORTS" "#if 1")
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
