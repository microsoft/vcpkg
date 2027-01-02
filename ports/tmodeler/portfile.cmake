if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_STATIC_LIBRARY)
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO eclipse-tmodeler/tmodeler-cpp
    REF "v${VERSION}"
    SHA512 d9a90e5313cc90b1a606274d382ba46a94f29909c0c334bd21893ab08b1430656a210e630d4c6c409841eff60c650df072902c9c6427b565d44a6491407bc23d
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DTMODELER_BUILD_TESTS=OFF
        -DTMODELER_BUILD_EXAMPLES=OFF
        -DTMODELER_INSTALL=ON
        -DTMODELER_SYSTEM_SQLITE=ON
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME TModeler CONFIG_PATH lib/cmake/TModeler)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE" "${SOURCE_PATH}/NOTICE")
