# Copacabana is a tree of CMake scripts, included by path rather than found by find_package.
set(VCPKG_POLICY_CMAKE_HELPER_PORT enabled)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO jfalcou/copacabana
    REF "v${VERSION}"
    SHA512 a834cd9cadd2a9f756aa7a55ea2e5349b5150fe75477e6e046d33616999f7c30316cf258e3f8c1a32c994d1f057aba64ac8d28fd5184728e1a1410957941422e
    HEAD_REF main
)

file(INSTALL "${SOURCE_PATH}/copacabana" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/vcpkg-port-config.cmake"
             DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
