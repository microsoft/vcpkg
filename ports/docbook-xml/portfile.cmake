set(VCPKG_BUILD_TYPE release) # data only
set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

vcpkg_download_distfile(ARCHIVE
    URLS
        "https://archive.docbook.org/xml/${VERSION}/docbook-xml-${VERSION}.zip"
        "https://www.oasis-open.org/docbook/xml/${VERSION}/docbook-xml-${VERSION}.zip"
    FILENAME "docbook-xml-${VERSION}.zip"
    SHA512 1ee282fe86c9282610ee72c0e1d1acfc03f1afb9dc67166f438f2703109046479edb6329313ecb2949db27993077e077d111501c10b8769ebb20719eb6213d27
)

vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    NO_REMOVE_ONE_LEVEL
)

file(INSTALL "${SOURCE_PATH}/"
    DESTINATION "${CURRENT_PACKAGES_DIR}/share/xml/docbook/schema/dtd/${VERSION}"
    PATTERN "ChangeLog" EXCLUDE
)

# The license notices are in the DTD and in the ISO entity sets
file(READ "${SOURCE_PATH}/docbookx.dtd" dtd)
string(REGEX MATCH "Copyright 1992-2006[^>]*warranty\\." dtd_notice "${dtd}")
file(READ "${SOURCE_PATH}/ent/isolat1.ent" ent)
string(REGEX MATCH "\\(C\\) International Organization[^>]*all copies\\." ent_notice "${ent}")
if(dtd_notice STREQUAL "" OR ent_notice STREQUAL "")
    message(FATAL_ERROR "License notices not found")
endif()
file(WRITE "${CURRENT_BUILDTREES_DIR}/DocBook-DTD.txt" "${dtd_notice}\n")
file(WRITE "${CURRENT_BUILDTREES_DIR}/ISO-permission.txt" "${ent_notice}\n")
vcpkg_install_copyright(FILE_LIST "${CURRENT_BUILDTREES_DIR}/DocBook-DTD.txt" "${CURRENT_BUILDTREES_DIR}/ISO-permission.txt")
