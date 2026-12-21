set(OTL_VERSION 40516)

vcpkg_download_distfile(ARCHIVE
    URLS "http://otl.sourceforge.net/otlv4_${OTL_VERSION}.zip"
    FILENAME "otlv4_${OTL_VERSION}.zip"
    SHA512 9f207ce74241960d34ca94de781bea2e5d9e4fd8dc7dd62a671876939beb95b788fc4976664ef7b3c19d8800db647632fb4f3a3b46a2096772eaea2f929cc9a6
)

vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    NO_REMOVE_ONE_LEVEL
)

file(INSTALL "${SOURCE_PATH}/otlv${OTL_VERSION}.h"
    DESTINATION "${CURRENT_PACKAGES_DIR}/include/${PORT}"
    RENAME otlv4.h)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/otlv${OTL_VERSION}.h")
