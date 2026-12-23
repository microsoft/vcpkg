vcpkg_download_distfile(ARCHIVE
    URLS "http://www.colm.net/files/ragel/ragel-${VERSION}.tar.gz"
    FILENAME "ragel-${VERSION}.tar.gz"
    SHA512 223529a5475d5f7da57e5c3c2c91a99ee98f7833f9a315eac45210a41af31bbef7a0dc6c8f55c9a096e3662089924fdb84e8ff6801c93953db5e52061639f78f
)

vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    PATCHES
        0001-remove-unistd-h.patch
)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/config.h" DESTINATION "${SOURCE_PATH}/ragel")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()

set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
