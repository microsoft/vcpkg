vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Chlumsky/artery-font-format
    REF 24509f7fbc896141d6e7cf686ea62a0dad992e1e
    SHA512 ae0654b6116ae746ef2a374e7d77dccb11a46cdffde5acbb43c92fbb2e5c9ffc4273d75c214423cd9071b23eaa06afb44132eac0f65187d4d54e47f73abf5abd
    PATCHES
        cmake_install.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(
    CONFIG_PATH share/artery-font
)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
)

vcpkg_install_copyright(
    FILE_LIST "${SOURCE_PATH}/LICENSE.txt"
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage"
     DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug")
