string(REPLACE "." "" ARCHIVE_VERSION "${VERSION}")

vcpkg_download_distfile(ARCHIVE
    URLS "https://www.scintilla.org/scintilla${ARCHIVE_VERSION}.zip"
    FILENAME "scintilla${ARCHIVE_VERSION}.zip"
    SHA512 a38db4d5ea0f32cddf38c47d0d7f75ddcdcc73b8fa0899eb6a6a7b253068652c946c5f3c1d2606d4a512ae3513c1496705f2e875d702fe025537e5307e21d7d1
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

file(INSTALL "${SOURCE_PATH}/include/" DESTINATION "${CURRENT_PACKAGES_DIR}/include/${PORT}" FILES_MATCHING PATTERN "*.*")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/License.txt")
