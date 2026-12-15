# Download the xlnt source code
set(ARCHIVE_NAME "xlnt-${VERSION}.tar.gz")
set(ARCHIVE_SHA512 4b82aecc46528ffd8d3a6542c373a986ebca10c5712d9ada903eec9461c0fa05a624366b581d1d1fe17a8cfcc74bb8b33091ee8e2d96ac28a6dea21fe8c70ab7)
vcpkg_download_distfile(ARCHIVE
    URLS "https://github.com/xlnt-community/xlnt/archive/5e9031609de48ebc5bcecd14828216b4928d0eb4.tar.gz"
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

vcpkg_copy_pdbs()

vcpkg_fixup_pkgconfig()
