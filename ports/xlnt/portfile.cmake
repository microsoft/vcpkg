# Download the xlnt source code
set(ARCHIVE_NAME "xlnt-${VERSION}.tar.gz")
set(ARCHIVE_SHA512 4c2aae2fb9c4efb6b39345a80d3da808bc9a2ef2665ac3e353ca72d1aaee9e8f93662a7f5f143bf6a13055bbd6c76fe0b3671fb367557295cd11d78df723618e)
vcpkg_download_distfile(ARCHIVE
    URLS "https://github.com/xlnt-community/xlnt/archive/ab524b4971429e0acccb675c5bf201ed85e86e4c.tar.gz"
#    URLS "https://github.com/xlnt-community/xlnt/archive/v${VERSION}.tar.gz"
    FILENAME "${ARCHIVE_NAME}"
    SHA512 ${ARCHIVE_SHA512}
)

# Extract the source archive
vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    PATCHES
        fix-configure-dependencies.patch
)

# Download the libstudxml dependencies and copy it to the third-party folder as expected by xlnt (outside vcpkg libstudxml is included as a git submodule)
vcpkg_from_git(
    OUT_SOURCE_PATH SOURCE_PATH_LIBSTUDXML
    URL https://git.codesynthesis.com/libstudxml/libstudxml.git
    FETCH_REF v1.1.0
    REF 4b801ce48b65cc12972b3a817024541614b03395
    HEAD_REF master
)
file(COPY "${SOURCE_PATH_LIBSTUDXML}/" DESTINATION "${SOURCE_PATH}/third-party/libstudxml")

if(VCPKG_LIBRARY_LINKAGE STREQUAL dynamic)
    set(STATIC OFF)
else()
    set(STATIC ON)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    DISABLE_PARALLEL_CONFIGURE
    OPTIONS -DTESTS=OFF -DSAMPLES=OFF -DBENCHMARKS=OFF -DSTATIC=${STATIC}
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/xlnt)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/share/man")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

vcpkg_copy_pdbs()

vcpkg_fixup_pkgconfig()
