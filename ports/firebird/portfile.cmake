# The client resolves plugins, firebird.msg and tzdata from a single root directory.
# Plugins are binaries that differ between release and debug, so the debug client's root is <triplet>/debug.
set(VCPKG_POLICY_ALLOW_DEBUG_SHARE enabled)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO FirebirdSQL/firebird
    REF "v${VERSION}"
    SHA512 6908ad0febe399c9ca9df016fd33198af41cbfffe9b4f91e160aab48a852cb2f946047a6125bb8db8e2d0137a4f632138c80d3915a56316e27a5dba902889f7b
    HEAD_REF master
    PATCHES
        windows-paths.patch
        osx-icu-rpath.patch
        osx-unvcpkg.patch
        client-only-termcap.patch
        client-only-re2.patch
)

# Only decNumber, ttmath and ICU's tzdata are used from the bundled third-party sources.
file(GLOB FIREBIRD_EXTERN_DIRS LIST_DIRECTORIES true "${SOURCE_PATH}/extern/*" "${SOURCE_PATH}/extern/icu/*")
list(REMOVE_ITEM FIREBIRD_EXTERN_DIRS
    "${SOURCE_PATH}/extern/decNumber"
    "${SOURCE_PATH}/extern/ttmath"
    "${SOURCE_PATH}/extern/icu"
    "${SOURCE_PATH}/extern/icu/tzdata"
)
file(REMOVE_RECURSE ${FIREBIRD_EXTERN_DIRS})

if(VCPKG_TARGET_IS_WINDOWS)
    include("${CMAKE_CURRENT_LIST_DIR}/windows/portfile.cmake")
else()
    include("${CMAKE_CURRENT_LIST_DIR}/posix/portfile.cmake")
endif()

# Copy common files

file(
    INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage"
    DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}"
)

vcpkg_install_copyright(
    COMMENT "Firebird is distributed under the IPL and the IDPL. It includes decNumber (ICU-license.html) and TTMath (ttmathmisc.h)."
    FILE_LIST
        "${SOURCE_PATH}/builds/install/misc/IPLicense.txt"
        "${SOURCE_PATH}/builds/install/misc/IDPLicense.txt"
        "${SOURCE_PATH}/extern/decNumber/ICU-license.html"
        "${SOURCE_PATH}/extern/ttmath/ttmathmisc.h"
)

file(
    INSTALL "${CMAKE_CURRENT_LIST_DIR}/unofficial-${PORT}-config.cmake"
    DESTINATION "${CURRENT_PACKAGES_DIR}/share/unofficial-${PORT}"
)
