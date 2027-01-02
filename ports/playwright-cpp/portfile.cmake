vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO stescobedo92/playwright-cpp
    REF "v${VERSION}"
    SHA512 bd43861b619c353f7b853502ba45c649e971ba4a438a7c93b12a8b1feba0d6f1c3bbd0235f60fdbb43682f6b4e6feeec5b625bff013e080d9583ad5c082afc49
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DPW_BUILD_TESTS=OFF
        -DPW_BUILD_EXAMPLES=OFF
        -DPW_USE_SYSTEM_DEPS=ON
        -DPW_EMBED_DRIVER_PATH=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH "lib/cmake/${PORT}")

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share")
file(REMOVE
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/LICENSE"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/README.md"
)
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
