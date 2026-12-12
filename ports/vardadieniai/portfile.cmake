vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO ello-lithuania/lietuviski-vardadieniai
    REF "c-v${VERSION}"
    SHA512 1416911350fee4d33812ccbb99c5bf3f1778b90bf13f19b1922c1a35d47eccb78f6f8f649793b879cae6129ce535bb22273282a9aab68725b4071eb26e13c590
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/c"
    OPTIONS
        -DVARDADIENIAI_BUILD_TESTS=OFF
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/vardadieniai)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/c/LICENSE" "${SOURCE_PATH}/LICENSE")
