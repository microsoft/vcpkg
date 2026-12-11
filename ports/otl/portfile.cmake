set(OTL_VERSION 40515)

vcpkg_download_distfile(ARCHIVE
    URLS "http://otl.sourceforge.net/otlv4_${OTL_VERSION}.zip"
    FILENAME "otlv4_${OTL_VERSION}.zip"
    SHA512 b64457e7b57a2be15117a5ec47c2eedcd369b05eb304c5f4dab14de662056822d1307edec0c871263c73a13fe65aeba3e8f0c8c73bcf45b3504d9b6c2c6af1b0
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
