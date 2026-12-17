# Copacabana is a tree of CMake scripts, included by path rather than found by find_package.
set(VCPKG_POLICY_CMAKE_HELPER_PORT enabled)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO jfalcou/copacabana
    REF "v${VERSION}"
    SHA512 a6f2a3dba48f49bd0439f98e8e218f61cf9ad6822b5561f43f8de68e06f9e50edde347bcf856d74a5aedbd23b9e33db05cde80a435e5ff520ee7277dd96d3dd5
    HEAD_REF main
)

file(INSTALL "${SOURCE_PATH}/copacabana" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/vcpkg-port-config.cmake"
             DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
