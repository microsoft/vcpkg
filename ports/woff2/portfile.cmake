vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO google/woff2
    REF "v${VERSION}"
    SHA512 c61447f633e521535b97a19826537ed23927c7709d74143c6fb39eb86c93635010883935f047da128389cb0b90e8e41780bacb695fc821cc67576b92c003e00f
    HEAD_REF master
    PATCHES
        0001-unofficial-brotli.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DCANONICAL_PREFIXES=ON
)

vcpkg_cmake_install()
vcpkg_fixup_pkgconfig()
vcpkg_copy_pdbs()

file(COPY "${CURRENT_PACKAGES_DIR}/bin/" DESTINATION "${CURRENT_PACKAGES_DIR}/tools/woff2")
file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/bin"
    "${CURRENT_PACKAGES_DIR}/debug/bin"
    "${CURRENT_PACKAGES_DIR}/debug/include"
)

vcpkg_copy_tool_dependencies("${CURRENT_PACKAGES_DIR}/tools/woff2")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
