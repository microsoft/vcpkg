vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO liquidaty/zsv
    REF "v${VERSION}"
    SHA512 627180d9e0ff445606a54c0576252ff926b398984e38514416b97fa9f580820ca0b072c158d1591b91b86b7399fc77a1cdfe20ff14e0bf45333463b3820e53fa
    HEAD_REF main
)

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

set(ZSV_BUILD_DIR_DEBUG "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-dbg")
set(ZSV_BUILD_DIR_RELEASE "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel")
set(ZSV_STAGED_DIR_DEBUG "${ZSV_BUILD_DIR_DEBUG}/staged")
set(ZSV_STAGED_DIR_RELEASE "${ZSV_BUILD_DIR_RELEASE}/staged")

set(ZSV_MAKE_OPTIONS "")
if(VCPKG_TARGET_IS_OSX)
    vcpkg_cmake_get_vars(zsv_cmake_vars_file)
    include("${zsv_cmake_vars_file}")
    set(OSX_CC "${CURRENT_BUILDTREES_DIR}/osx-cc")
    file(WRITE "${OSX_CC}" "#!/bin/sh\nexec ${VCPKG_DETECTED_CMAKE_C_COMPILER} ${VCPKG_DETECTED_CMAKE_C_FLAGS} \"$@\"\n")
    file(CHMOD "${OSX_CC}" PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)
    list(APPEND ZSV_MAKE_OPTIONS "CC=${OSX_CC}")
endif()

vcpkg_make_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    COPY_SOURCE
    DISABLE_DEFAULT_OPTIONS
    OPTIONS "--arch=none" ${ZSV_MAKE_OPTIONS}
    OPTIONS_DEBUG "--prefix=${ZSV_STAGED_DIR_DEBUG}"
    OPTIONS_RELEASE "--prefix=${ZSV_STAGED_DIR_RELEASE}"
)

vcpkg_make_install(
    MAKEFILE "Makefile"
    OPTIONS "-C" "src" "VERSION=${VERSION}" ${ZSV_MAKE_OPTIONS}
    OPTIONS_DEBUG "DEBUG=1"
    TARGETS "install"
)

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
    set(PREFIX "${CURRENT_INSTALLED_DIR}/debug")
    configure_file("${CMAKE_CURRENT_LIST_DIR}/zsv.pc.in" "${ZSV_BUILD_DIR_DEBUG}/zsv.pc" @ONLY)
    file(INSTALL "${ZSV_BUILD_DIR_DEBUG}/zsv.pc" DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig")
endif()

if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "release")
    set(PREFIX "${CURRENT_INSTALLED_DIR}")
    configure_file("${CMAKE_CURRENT_LIST_DIR}/zsv.pc.in" "${ZSV_BUILD_DIR_RELEASE}/zsv.pc" @ONLY)
    file(INSTALL "${ZSV_BUILD_DIR_RELEASE}/zsv.pc" DESTINATION "${CURRENT_PACKAGES_DIR}/lib/pkgconfig")
endif()

vcpkg_fixup_pkgconfig()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)
