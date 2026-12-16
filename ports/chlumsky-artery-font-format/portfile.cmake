vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Chlumsky/artery-font-format
    REF 24509f7fbc896141d6e7cf686ea62a0dad992e1e
    SHA512 ae0654b6116ae746ef2a374e7d77dccb11a46cdffde5acbb43c92fbb2e5c9ffc4273d75c214423cd9071b23eaa06afb44132eac0f65187d4d54e47f73abf5abd
)

file(INSTALL
    "${SOURCE_PATH}/artery-font"
    DESTINATION "${CURRENT_PACKAGES_DIR}/include"
    FILES_MATCHING
        PATTERN "*.h"
        PATTERN "*.hpp"
)

vcpkg_install_copyright(
    FILE_LIST "${SOURCE_PATH}/LICENSE.txt"
)
