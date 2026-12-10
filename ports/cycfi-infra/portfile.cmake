vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO cycfi/infra
    REF f78bd0815c4d4e852bdd89711217d7cef0e8575f
    SHA512 d018c7a18aa530194085fe3e202ea55005f35518dfd89f52187f9e7d89157468b647ffe8e310390491f9abe445a9ed0345d9de2a5744161c7881c0f8948be541
    HEAD_REF master
    PATCHES
        fix-utf8-header-standalone.patch
)

set(VCPKG_BUILD_TYPE release)

file(INSTALL "${SOURCE_PATH}/include/infra" DESTINATION "${CURRENT_PACKAGES_DIR}/include"
    PATTERN "catch.hpp" EXCLUDE
    PATTERN "doctest.hpp" EXCLUDE
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/unofficial-cycfi-infra-config.cmake"
    DESTINATION "${CURRENT_PACKAGES_DIR}/share/unofficial-cycfi-infra")

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/include/infra/string_view.hpp"
    "${SOURCE_PATH}/include/infra/utf8_utils.hpp"
)
