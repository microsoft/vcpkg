if(NOT VCPKG_TARGET_IS_WINDOWS OR VCPKG_CMAKE_SYSTEM_NAME OR
   NOT VCPKG_TARGET_ARCHITECTURE STREQUAL "x64" OR
   NOT VCPKG_CRT_LINKAGE STREQUAL "dynamic" OR
   NOT VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
    message(FATAL_ERROR "Domleaf requires Windows desktop x64 and the dynamic MSVC ABI.")
endif()

vcpkg_download_distfile(archive
    URLS "https://github.com/Rckov/Domleaf/releases/download/v${VERSION}/Domleaf.Host.Cpp.zip"
    FILENAME "domleaf-${VERSION}-cpp.zip"
    SHA512 7c03818f5aac43d5ab957a188d86cb9c734ebd8505bcd1d9f01ab8bf37e495811a032b139b2264795a2e09a9684d7582f833f5474c1eb9f3656f6b2440616933
)
vcpkg_extract_source_archive(sdk ARCHIVE "${archive}" NO_REMOVE_ONE_LEVEL)
foreach(dir IN ITEMS bin lib include share)
    file(INSTALL "${sdk}/${dir}" DESTINATION "${CURRENT_PACKAGES_DIR}")
endforeach()
file(RENAME "${CURRENT_PACKAGES_DIR}/share/domleaf/LICENSE" "${CURRENT_PACKAGES_DIR}/share/domleaf/copyright")

# Check the consuming compiler as a custom Windows triplet can select a different ABI.
file(APPEND "${CURRENT_PACKAGES_DIR}/share/domleaf/DomleafConfig.cmake" [=[
if(NOT MSVC OR NOT MSVC_CXX_ARCHITECTURE_ID STREQUAL "x64" OR
   (CMAKE_MSVC_RUNTIME_LIBRARY AND NOT CMAKE_MSVC_RUNTIME_LIBRARY MATCHES "DLL$") OR
   CMAKE_BUILD_TYPE MATCHES "^[Dd][Ee][Bb][Uu][Gg]$")
    message(FATAL_ERROR "Domleaf requires an MSVC-compatible x64 Release build using the dynamic CRT.")
endif()
set_property(TARGET Domleaf::Cpp PROPERTY MAP_IMPORTED_CONFIG_DEBUG Debug)
]=])

# The upstream release contains only release-CRT binaries.
set(VCPKG_POLICY_MISMATCHED_NUMBER_OF_BINARIES enabled)
set(VCPKG_POLICY_ONLY_RELEASE_CRT enabled)
