#header-only library
vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Ableton/link
    REF "Link-${VERSION}"
    SHA512 a855156f49220a7ea0ab4391e204fa7fa220258da7e4aebdc3d5b9877d124a3e6ea57e86e0a2076eb4386cbfaa07d88704ee2587911882bbe28f8255c82e1d49
    HEAD_REF master
    PATCHES
        replace_local_asiostandalone_by_vcpkg_asio.patch
        replace_asiosdk_download_by_vcpkg_asiosdk.patch
        replace_local_catch_by_vcpkg_catch2.patch
        fix_cmake_config.patch
        no-werror.patch
)

# Note that the dependencies ASIO and ASIOSDK are completely different things:
# -ASIO (ASyncronous IO) is a cross-platform C++ library for network and low-level I/O programming
# -ASIOSDK is the SDK for the Steinberg ASIO (Audio Stream Input/Output) driver, for professional Windows audio applications

file(REMOVE_RECURSE "${SOURCE_PATH}/ci")
file(REMOVE_RECURSE "${SOURCE_PATH}/modules")
file(REMOVE_RECURSE "${SOURCE_PATH}/third_party")

set(NEED_CATCH2 OFF)
if ("coretest" IN_LIST FEATURES)
    set(NEED_CATCH2 ON)
endif()
if ("discoverytest" IN_LIST FEATURES)
    set(NEED_CATCH2 ON)
endif()

set(LINK_BUILD_TOOLS_WITH_AUDIO OFF)
if("hut" IN_LIST FEATURES OR "audiohut" IN_LIST FEATURES)
    set(LINK_BUILD_TOOLS_WITH_AUDIO ON)
endif()
set(FEATURE_OPTIONS "-DLINK_BUILD_TOOLS_WITH_AUDIO=${LINK_BUILD_TOOLS_WITH_AUDIO}")
if(VCPKG_TARGET_IS_WINDOWS)
    # Need Steinberg ASIO audio driver SDK (only this low-latency audio driver makes the developer tool 'hut' and 'audiohut' useful on Windows)
    list(APPEND FEATURE_OPTIONS "-DLINK_BUILD_ASIO=${LINK_BUILD_TOOLS_WITH_AUDIO}")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DLINK_BUILD_TESTS=${NEED_CATCH2}
        ${FEATURE_OPTIONS}
    MAYBE_UNUSED_VARIABLES
        LINK_BUILD_TOOLS_WITH_AUDIO # Used only by the tools with audio IO backend.
)

# Helper function to build and install helper executables
function(install_test_executable FEATURE_NAME TARGET_NAME)
    if(${FEATURE_NAME} IN_LIST FEATURES)
        vcpkg_cmake_build(TARGET ${TARGET_NAME})
        file(INSTALL "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel/bin/${TARGET_NAME}${VCPKG_TARGET_EXECUTABLE_SUFFIX}"
             TYPE PROGRAM
             DESTINATION "${CURRENT_PACKAGES_DIR}/tools/${PORT}")
        if(NOT VCPKG_BUILD_TYPE)
            file(INSTALL "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-dbg/bin/${TARGET_NAME}${VCPKG_TARGET_EXECUTABLE_SUFFIX}"
                 TYPE PROGRAM
                 DESTINATION "${CURRENT_PACKAGES_DIR}/debug/tools/${PORT}")
        endif()
    endif()
endfunction()

# Install test executables
install_test_executable("coretest" "LinkCoreTest")
install_test_executable("discoverytest" "LinkDiscoveryTest")
install_test_executable("hut" "LinkHut")
install_test_executable("audiohut" "LinkAudioHut")
install_test_executable("hutsilent" "LinkHutSilent")

# We must not correct the CMake include path before build
file(READ "${SOURCE_PATH}/cmake_include/ConfigureAbletonLink.cmake" CONFIG_CONTENT)
string(REPLACE "\${PATH_TO_LINK}/include/ableton/Link.hpp" "\${PATH_TO_LINK}/../../include/ableton/Link.hpp" CONFIG_CONTENT "${CONFIG_CONTENT}")
string(REPLACE "\${PATH_TO_LINK}/include" "\${PATH_TO_LINK}/../../include" CONFIG_CONTENT "${CONFIG_CONTENT}")
file(WRITE "${SOURCE_PATH}/cmake_include/ConfigureAbletonLink.cmake" "${CONFIG_CONTENT}")

file(INSTALL "${SOURCE_PATH}/AbletonLinkConfig.cmake" DESTINATION "${CURRENT_PACKAGES_DIR}/share/abletonlink")
file(INSTALL "${SOURCE_PATH}/cmake_include/" DESTINATION "${CURRENT_PACKAGES_DIR}/share/abletonlink/cmake_include/")
file(INSTALL "${SOURCE_PATH}/include/" DESTINATION "${CURRENT_PACKAGES_DIR}/include" PATTERN "CMakeLists.txt" EXCLUDE)
vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE.md"
    "${SOURCE_PATH}/GNU-GPL-v2.0.md"
)
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
