if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_STATIC_LIBRARY)
endif()

# git: not cachable
# tinyfiledialogs-current.zip: changing SHA512
# last resort: explicit source files
# Reviewers may compare git and zip sources at the time of the port update.
set(ref 406ec28ea03ab6afb0cbbf0aefa132277a212633)
string(SUBSTRING "${ref}" 0 7 short_ref)
vcpkg_download_distfile(tinyfiledialogs_c_file
    URLS "https://sourceforge.net/p/tinyfiledialogs/code/ci/${ref}/tree/tinyfiledialogs.c?format=raw"
    FILENAME "tinyfiledialogs-${short_ref}.c"
    SHA512 5c6099f59d974a00b58be3fd13f559e4a300d220394859455d86e06be25e3e60ee4b33fe69600477acd949309032f18ef0344d6c50c29124ffccd066a8658bc9
)
vcpkg_download_distfile(tinyfiledialogs_h_file
    URLS "https://sourceforge.net/p/tinyfiledialogs/code/ci/${ref}/tree/tinyfiledialogs.h?format=raw"
    FILENAME "tinyfiledialogs-${short_ref}.h"
    SHA512 8e06b457e64d2ec6a187dfe75279d9fc4dc944e2ec984b58a2cd91a7eac4112e9aacc47cdc73afcbf1da722d52907d82924c339ce444ab443742b2ba447e2e88
)

file(READ "${tinyfiledialogs_c_file}" c_source)
if(NOT c_source MATCHES "tinyfd_version.8. = \"([^\"]*)\"" OR NOT CMAKE_MATCH_1 STREQUAL VERSION)
    message(FATAL_ERROR "Source doesn't declare match version ${VERSION}.")
elseif(NOT c_source MATCHES [[- License -[\r\n]*(.*)]])
    message(FATAL_ERROR "Failed to parse license from tinyfiledialogs.c")
endif()
string(REGEX REPLACE " *__*.*" "" license "${CMAKE_MATCH_1}")

set(source_path "${CURRENT_BUILDTREES_DIR}/src/${short_ref}")
file(MAKE_DIRECTORY "${source_path}")
file(COPY_FILE "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" "${source_path}/CMakeLists.txt")
file(COPY_FILE "${tinyfiledialogs_c_file}" "${source_path}/tinyfiledialogs.c")
file(COPY_FILE "${tinyfiledialogs_h_file}" "${source_path}/tinyfiledialogs.h")

vcpkg_cmake_configure(
    SOURCE_PATH "${source_path}"
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

file(WRITE "${CURRENT_PACKAGES_DIR}/share/${PORT}/copyright" "${license}")
