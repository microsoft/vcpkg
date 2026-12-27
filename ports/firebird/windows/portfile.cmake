vcpkg_acquire_msys(MSYS_ROOT PACKAGES unzip)
vcpkg_add_to_path(${MSYS_ROOT}/usr/bin)

if(VCPKG_TARGET_ARCHITECTURE STREQUAL "x86")
    set(FB_ARCH_OUT "Win32")
    set(FB_PROCESSOR_ARCHITECTURE "x86")
elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "x64")
    set(FB_ARCH_OUT "x64")
    set(FB_PROCESSOR_ARCHITECTURE "AMD64")
elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm64")
    set(FB_ARCH_OUT "arm64")
    set(FB_PROCESSOR_ARCHITECTURE "ARM64")
endif()

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    set(FB_BUILD_ARGS "CLIENT_ONLY=STATIC")
else()
    set(FB_BUILD_ARGS CLIENT_ONLY)
endif()

list(APPEND FB_BUILD_ARGS
    WITHOUT_CLOOP_GENERATION
    WITH_SYSTEM_BOOST
    WITH_SYSTEM_TOMMATH
    WITH_SYSTEM_ZLIB
    WITH_SYSTEM_ICU
)

# Make headers and libraries from vcpkg visible to the compiler and linker.
file(TO_NATIVE_PATH "${CURRENT_INSTALLED_DIR}/include" FB_VCPKG_INCLUDE_DIR)
file(TO_NATIVE_PATH "${CURRENT_HOST_INSTALLED_DIR}/include" FB_VCPKG_HOST_INCLUDE_DIR)
set(ENV{INCLUDE} "${FB_VCPKG_INCLUDE_DIR};${FB_VCPKG_HOST_INCLUDE_DIR};$ENV{INCLUDE}")

file(TO_NATIVE_PATH "${CURRENT_INSTALLED_DIR}/lib" FB_VCPKG_LIB_DIR)
file(TO_NATIVE_PATH "${CURRENT_INSTALLED_DIR}/debug/lib" FB_VCPKG_DEBUG_LIB_DIR)
set(FB_ORIGINAL_LIB "$ENV{LIB}")

# MSBuild ignores INCLUDE and LIB unless UseEnv is true (read as a property from the environment).
set(ENV{UseEnv} true)

if("chacha" IN_LIST FEATURES)
    list(APPEND FB_BUILD_ARGS WITH_SYSTEM_TOMCRYPT)
else()
    list(APPEND FB_BUILD_ARGS WITHOUT_TOMCRYPT)
endif()


# Release build

if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "release")
    set(ENV{LIB} "${FB_VCPKG_LIB_DIR};${FB_ORIGINAL_LIB}")

    vcpkg_execute_build_process(
        COMMAND ${CMAKE_COMMAND} -E env
            "FB_PROCESSOR_ARCHITECTURE=${FB_PROCESSOR_ARCHITECTURE}"
            run_all.bat
            JUSTBUILD
            RELEASE
            ${FB_BUILD_ARGS}
        WORKING_DIRECTORY "${SOURCE_PATH}/builds/win32"
        LOGNAME configure-${TARGET_TRIPLET}-rel
    )

    file(
        INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_release/include"
        DESTINATION "${CURRENT_PACKAGES_DIR}"
    )

    if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
        file(
            INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_release/lib/fbclient_static_ms.lib"
            DESTINATION "${CURRENT_PACKAGES_DIR}/lib"
        )
    else()
        file(
            INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_release/lib/fbclient_ms.lib"
            DESTINATION "${CURRENT_PACKAGES_DIR}/lib"
        )

        file(
            INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_release/fbclient.dll"
            DESTINATION "${CURRENT_PACKAGES_DIR}/bin"
        )

        file(
            INSTALL "${SOURCE_PATH}/temp/${FB_ARCH_OUT}/release/yvalve/fbclient.pdb"
            DESTINATION "${CURRENT_PACKAGES_DIR}/bin"
        )
    endif()

    file(GLOB PLUGINS_FILES_RELEASE
        "${SOURCE_PATH}/output_${FB_ARCH_OUT}_release/plugins/*"
    )
    if(PLUGINS_FILES_RELEASE)
        file(
            INSTALL ${PLUGINS_FILES_RELEASE}
            DESTINATION "${CURRENT_PACKAGES_DIR}/plugins/${PORT}"
        )
    endif()

    file(
        INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_release/firebird.msg"
        DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}"
    )

    file(
        INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_release/tzdata"
        DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}"
    )
endif()


# Debug build

if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "debug")
    set(ENV{LIB} "${FB_VCPKG_DEBUG_LIB_DIR};${FB_ORIGINAL_LIB}")

    vcpkg_execute_build_process(
        COMMAND ${CMAKE_COMMAND} -E env
            "FB_PROCESSOR_ARCHITECTURE=${FB_PROCESSOR_ARCHITECTURE}"
            run_all.bat
            JUSTBUILD
            DEBUG
            CLIENT_ONLY
            ${FB_BUILD_ARGS}
        WORKING_DIRECTORY "${SOURCE_PATH}/builds/win32"
        LOGNAME configure-${TARGET_TRIPLET}-dbg
    )

    if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
        file(
            INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_debug/lib/fbclient_static_ms.lib"
            DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib"
        )
    else()
        file(
            INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_debug/lib/fbclient_ms.lib"
            DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib"
        )

        file(
            INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_debug/fbclient.dll"
            DESTINATION "${CURRENT_PACKAGES_DIR}/debug/bin"
        )

        file(
            INSTALL "${SOURCE_PATH}/temp/${FB_ARCH_OUT}/debug/yvalve/fbclient.pdb"
            DESTINATION "${CURRENT_PACKAGES_DIR}/debug/bin"
        )
    endif()

    file(GLOB PLUGINS_FILES_DEBUG
        "${SOURCE_PATH}/output_${FB_ARCH_OUT}_debug/plugins/*"
    )
    if(PLUGINS_FILES_DEBUG)
        file(
            INSTALL ${PLUGINS_FILES_DEBUG}
            DESTINATION "${CURRENT_PACKAGES_DIR}/debug/plugins/${PORT}"
        )
    endif()

    file(
        INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_debug/firebird.msg"
        DESTINATION "${CURRENT_PACKAGES_DIR}/debug/share/${PORT}"
    )

    file(
        INSTALL "${SOURCE_PATH}/output_${FB_ARCH_OUT}_debug/tzdata"
        DESTINATION "${CURRENT_PACKAGES_DIR}/debug/share/${PORT}"
    )
endif()
