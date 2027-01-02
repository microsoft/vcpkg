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
    file(INSTALL "${sdk}/${dir}" DESTINATION "${CURRENT_PACKAGES_DIR}"
        PATTERN "LICENSE" EXCLUDE PATTERN "THIRD-PARTY-NOTICES.txt" EXCLUDE
        PATTERN "Domleaf.dll.lib" EXCLUDE)
endforeach()

set(notices "${sdk}/share/domleaf/THIRD-PARTY-NOTICES.txt")
if(VERSION STREQUAL "0.4.5" AND NOT EXISTS "${notices}")
    # This immutable release predates the upstream notices file.
    set(notices "${CMAKE_CURRENT_LIST_DIR}/THIRD-PARTY-NOTICES.txt")
endif()
vcpkg_install_copyright(FILE_LIST "${sdk}/share/domleaf/LICENSE" "${notices}")

# The native DLL also exports private Stylo functions. Expose only the Domleaf
# C ABI to consumers of the import library; keep the upstream DLL intact.
find_program(dumpbin NAMES dumpbin REQUIRED)
find_program(librarian NAMES lib REQUIRED)
execute_process(COMMAND "${dumpbin}" /nologo /exports "${sdk}/bin/Domleaf.dll"
    OUTPUT_VARIABLE exports COMMAND_ERROR_IS_FATAL ANY)
string(REGEX MATCHALL "[ \t]domleaf_[a-z0-9_]+[\r\n]" public_symbols "${exports}")
if(NOT public_symbols)
    message(FATAL_ERROR "No Domleaf C ABI exports found in Domleaf.dll")
endif()
list(TRANSFORM public_symbols STRIP)
list(JOIN public_symbols "\n" public_symbols)
file(WRITE "${CURRENT_BUILDTREES_DIR}/domleaf.def" "LIBRARY Domleaf.dll\nEXPORTS\n${public_symbols}\n")
vcpkg_execute_required_process(
    COMMAND "${librarian}" /nologo /machine:x64 /def:domleaf.def /out:Domleaf.dll.lib
    WORKING_DIRECTORY "${CURRENT_BUILDTREES_DIR}"
    LOGNAME "import-library-${TARGET_TRIPLET}")
file(INSTALL "${CURRENT_BUILDTREES_DIR}/Domleaf.dll.lib" DESTINATION "${CURRENT_PACKAGES_DIR}/lib")

# Check the consuming compiler as a custom Windows triplet can select a different ABI.
file(APPEND "${CURRENT_PACKAGES_DIR}/share/domleaf/DomleafConfig.cmake" [=[
if(NOT MSVC OR NOT MSVC_CXX_ARCHITECTURE_ID STREQUAL "x64" OR
   CMAKE_BUILD_TYPE MATCHES "^[Dd][Ee][Bb][Uu][Gg]$")
    message(FATAL_ERROR "Domleaf requires an MSVC-compatible x64 Release build using the dynamic CRT.")
endif()
# Evaluate the consuming target's runtime after CMake selects the configuration.
# An unset property uses CMake's default dynamic CRT. Debug has no SDK binary.
set(_domleaf_crt "$<GENEX_EVAL:$<TARGET_PROPERTY:MSVC_RUNTIME_LIBRARY>>")
set_property(TARGET Domleaf::Cpp APPEND PROPERTY INTERFACE_LINK_LIBRARIES
    "$<$<AND:$<NOT:$<CONFIG:Debug>>,$<BOOL:${_domleaf_crt}>,$<NOT:$<STREQUAL:${_domleaf_crt},MultiThreadedDLL>>>:Domleaf::RequiresDynamicReleaseCRT>")
unset(_domleaf_crt)
set_property(TARGET Domleaf::Cpp PROPERTY MAP_IMPORTED_CONFIG_DEBUG Debug)
]=])

# The upstream release contains only release-CRT binaries.
set(VCPKG_POLICY_MISMATCHED_NUMBER_OF_BINARIES enabled)
set(VCPKG_POLICY_ONLY_RELEASE_CRT enabled)
