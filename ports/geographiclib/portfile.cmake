vcpkg_from_sourceforge(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO geographiclib
    REF distrib-C++
    FILENAME "GeographicLib-${VERSION}.tar.gz"
    SHA512 7b82ffe1c31cb7a3f8c12040c5db27c860a38aba8ba25d015e5077593f3e2d9d27dce53e4ff21db93a00a307a11197d0e595b79251ec2a9141348acad73ec574
    )

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        "tools" TOOLS
)

# GeographicLib's CMakeLists.txt allows the installation directories for
# all the components to be set independently.  A "false" value, e.g., an
# empty string or OFF (-DBINDIR=OFF), indicates that the corresponding
# component should not be installed.
if(TOOLS)
    set(TOOL_OPTION "-DBINDIR=tools/${PORT}")
else()
    set(TOOL_OPTION -DBINDIR=OFF)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DCMAKEDIR=share/${PORT}"
        -DDOCDIR=OFF
        -DEXAMPLEDIR=OFF
        -DMANDIR=OFF
        -DSBINDIR=OFF
    OPTIONS_RELEASE
        ${TOOL_OPTION}
    OPTIONS_DEBUG
        -DBINDIR=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup()
vcpkg_copy_pdbs()

if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_MINGW)
    if(VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
        vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/lib/pkgconfig/geographiclib.pc" "-lGeographicLib_d" "-lGeographicLib-i")
        if(NOT VCPKG_BUILD_TYPE)
            vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig/geographiclib.pc" "-lGeographicLib_d" "-lGeographicLib_d-i")
        endif()
    else()
        vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/lib/pkgconfig/geographiclib.pc" "-lGeographicLib_d" "-lGeographicLib")
    endif()
endif()

vcpkg_fixup_pkgconfig()

if(tools IN_LIST FEATURES)
    vcpkg_copy_tool_dependencies("${CURRENT_PACKAGES_DIR}/tools/${PORT}")
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.txt"
        "${SOURCE_PATH}/src/kissfft.hh"
    COMMENT "GeographicLib also includes a C++ port of Chebfun's standardChop in src/Trigfun.cpp (Copyright 2017 by The University of Oxford and The Chebfun Developers), which is licensed under BSD-3-Clause. The full Chebfun license text is not included in the GeographicLib archive; see https://github.com/chebfun/chebfun/blob/master/LICENSE.txt."
)

# Install usage
configure_file("${CMAKE_CURRENT_LIST_DIR}/usage"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/usage" @ONLY)
