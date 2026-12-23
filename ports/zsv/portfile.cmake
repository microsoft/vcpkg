vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO liquidaty/zsv
    REF "v${VERSION}"
    SHA512 627180d9e0ff445606a54c0576252ff926b398984e38514416b97fa9f580820ca0b072c158d1591b91b86b7399fc77a1cdfe20ff14e0bf45333463b3820e53fa
    HEAD_REF main
    PATCHES fix-ini-prefix.patch
)

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

set(ZSV_BUILD_DIR_DEBUG "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-dbg")
set(ZSV_BUILD_DIR_RELEASE "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel")
set(ZSV_STAGED_DIR_DEBUG "${ZSV_BUILD_DIR_DEBUG}/staged")
set(ZSV_STAGED_DIR_RELEASE "${ZSV_BUILD_DIR_RELEASE}/staged")

vcpkg_make_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    COPY_SOURCE
    DISABLE_DEFAULT_OPTIONS
    OPTIONS "--arch=none"
    OPTIONS_DEBUG "--prefix=${ZSV_STAGED_DIR_DEBUG}"
    OPTIONS_RELEASE "--prefix=${ZSV_STAGED_DIR_RELEASE}"
)

if("cli" IN_LIST FEATURES)
    vcpkg_make_install(
        MAKEFILE "Makefile"
        OPTIONS "VERSION=${VERSION}"
        TARGETS "install"
    )
    vcpkg_copy_tools(
        TOOL_NAMES "zsv"
        SEARCH_DIR "${ZSV_STAGED_DIR_RELEASE}/bin"
    )
else()
    vcpkg_make_install(
        MAKEFILE "Makefile"
        OPTIONS "-C" "src" "VERSION=${VERSION}"
        TARGETS "install"
    )
endif()

# Install headers and Release/Debug libraries from staged directory
if(VCPKG_BUILD_TYPE STREQUAL "debug")
    file(INSTALL "${ZSV_STAGED_DIR_DEBUG}/include" DESTINATION "${CURRENT_PACKAGES_DIR}")
else()
    file(INSTALL "${ZSV_STAGED_DIR_RELEASE}/include" DESTINATION "${CURRENT_PACKAGES_DIR}")
endif()

if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "debug")
    file(INSTALL "${ZSV_STAGED_DIR_DEBUG}/lib/libzsv.a" DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib")
endif()

if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "release")
    file(INSTALL "${ZSV_STAGED_DIR_RELEASE}/lib/libzsv.a" DESTINATION "${CURRENT_PACKAGES_DIR}/lib")
endif()

# Generate portable pkg-config files
if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "debug")
    set(PREFIX "${CURRENT_PACKAGES_DIR}/debug")
    configure_file("${CMAKE_CURRENT_LIST_DIR}/zsv.pc.in" "${ZSV_BUILD_DIR_DEBUG}/zsv.pc" @ONLY)
    file(INSTALL "${ZSV_BUILD_DIR_DEBUG}/zsv.pc" DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig")
endif()
if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "release")
    set(PREFIX "${CURRENT_PACKAGES_DIR}")
    configure_file("${CMAKE_CURRENT_LIST_DIR}/zsv.pc.in" "${ZSV_BUILD_DIR_RELEASE}/zsv.pc" @ONLY)
    file(INSTALL "${ZSV_BUILD_DIR_RELEASE}/zsv.pc" DESTINATION "${CURRENT_PACKAGES_DIR}/lib/pkgconfig")
endif()
vcpkg_fixup_pkgconfig()

# Copy license/copyright
if("cli" IN_LIST FEATURES)
    vcpkg_install_copyright(
        FILE_LIST
        "${SOURCE_PATH}/LICENSE"
        "${SOURCE_PATH}/misc/THIRDPARTY.md"
    )
else()
    vcpkg_install_copyright(
        FILE_LIST
        "${SOURCE_PATH}/LICENSE"
    )
endif()

# Cleanup
file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)
