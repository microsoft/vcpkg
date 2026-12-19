vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO utilvo/pdf-ua-inspector
    REF "v${VERSION}"
    SHA512 c20046296872fe4503108b29e029835ca456eaa01a3331da1c18e92417e6b510d6eab42c765d01819d0f5a1ca2221466dc963590d792e1208bc5a8d4a60b5d10
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DPDF_UA_INSPECTOR_BUILD_TESTS=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/pdf-ua-inspector)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
