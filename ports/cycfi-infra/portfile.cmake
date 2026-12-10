vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO cycfi/infra
    REF 62a88cab2278ac843765c986edfd4d7393ae3db2
    SHA512 2928e091157b32f7f184a9944309b52e6b0f0e471a183fda6ee8ab499e58f3e924e49156a94ce13fbf4a7761c6b5a307335ffa71d5cfaf16c7b3f24bfabdacc8
    HEAD_REF master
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
