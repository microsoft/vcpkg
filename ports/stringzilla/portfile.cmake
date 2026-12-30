# Header-only library

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO ashvardanian/StringZilla
    REF "v${VERSION}"
    SHA512 12622f08b31f322d9d48c317f126e9b6d03c27ef0c2bf5c067d85e443414d4f3aa243cdb69de1e60f0f6f6594866b9661d0e77f5b151b24d0fb8dc0e786d0d6f
    HEAD_REF master
)

file(COPY "${SOURCE_PATH}/include" DESTINATION "${CURRENT_PACKAGES_DIR}")
file(REMOVE "${CURRENT_PACKAGES_DIR}/include/module.modulemap")

vcpkg_install_copyright(
    FILE_LIST "${SOURCE_PATH}/LICENSE"
    COMMENT "The generated Unicode data in include/stringzilla/utf8_norm/tables.h is derived from Unicode 17.0.0 data and licensed under Unicode-3.0. The upstream release does not include the full notice; see https://www.unicode.org/license.txt."
)
