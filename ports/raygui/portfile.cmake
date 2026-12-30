#header-only library
set(VCPKG_BUILD_TYPE release)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO raysan5/raygui
    REF "${VERSION}"
    SHA512 48b0a7459b758b1c0efd4151a51a30e925ed84474fb4fdf05e4ff7f501e5d078605e3731e9dfec53b79bc72db605549f0650e5171e56841fef4d3ad87a304382
    HEAD_REF master
)

file(INSTALL "${SOURCE_PATH}/src/raygui.h"  DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
