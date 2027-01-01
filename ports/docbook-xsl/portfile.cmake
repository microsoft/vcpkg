set(VCPKG_BUILD_TYPE release) # data only
set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

vcpkg_download_distfile(ARCHIVE
    URLS "https://github.com/docbook/xslt10-stylesheets/releases/download/release/${VERSION}/docbook-xsl-nons-${VERSION}.tar.bz2"
    FILENAME "docbook-xsl-nons-${VERSION}.tar.bz2"
    SHA512 d19aad5ae91c7f9a9690836bd472ec6e01a29eaeac6b1838b5c9ea54e2ef4cc90f515d7b6640fe94e909a5a51eee80cd32e2ccbee457de6f0c6652ea43325d7d
)

vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
)

# Only the stylesheets: no Java extensions, tools, slides (other licenses), webhelp, tests and docs.
# No xslthl definitions (Zlib), used only by the xslthl Java extension.
set(stylesheet_dirs
    assembly common eclipse epub epub3 fo highlighting html htmlhelp images javahelp
    lib manpages params profiling roundtrip template website xhtml xhtml-1_1 xhtml5
)
set(destination "${CURRENT_PACKAGES_DIR}/share/xml/docbook/stylesheet/docbook-xsl")
foreach(dir IN LISTS stylesheet_dirs)
    file(INSTALL "${SOURCE_PATH}/${dir}" DESTINATION "${destination}"
        PATTERN "build.xml" EXCLUDE
        PATTERN "*-hl.xml" EXCLUDE
        PATTERN "xslthl-config.xml" EXCLUDE
    )
endforeach()
file(INSTALL "${SOURCE_PATH}/catalog.xml" "${SOURCE_PATH}/VERSION" "${SOURCE_PATH}/VERSION.xsl" DESTINATION "${destination}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
