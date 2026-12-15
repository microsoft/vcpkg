string(REPLACE "." "" ARCHIVE_VERSION "${VERSION}")

vcpkg_download_distfile(ARCHIVE
    URLS "https://www.scintilla.org/scintilla${ARCHIVE_VERSION}.zip"
    FILENAME "scintilla${ARCHIVE_VERSION}.zip"
    SHA512 f88d50f6a4381f0fcb035342822e91bc165c31bf325432a35aec6d5f684ebe439b529382de0164231c911e384b542bf2f1e1de69d99943b0ae27c5fef205255f
)

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    list(APPEND PATCHES 0001-static-lib.patch)
endif()

if(VCPKG_CRT_LINKAGE STREQUAL "static")
    list(APPEND PATCHES 0002-static-crt.patch)
endif()

vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    SOURCE_BASE "${VERSION}"
    PATCHES
         ${PATCHES}
)

vcpkg_install_msbuild(
    SOURCE_PATH "${SOURCE_PATH}"
    PROJECT_SUBPATH Win32/Scintilla.vcxproj
)
vcpkg_copy_pdbs()

file(INSTALL "${SOURCE_PATH}/include/" DESTINATION "${CURRENT_PACKAGES_DIR}/include/${PORT}" FILES_MATCHING PATTERN "*.*")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/License.txt")
