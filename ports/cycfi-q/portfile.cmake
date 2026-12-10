vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO cycfi/q
    REF "v${VERSION}"
    SHA512 9a21477643881f634d84c6541161f2ce346b5718671fd4bfe53ac6432352add0a0c645646927eba89430fba2e86a30fe2b9c703cc1cb6bf85845c754327e6feb
    HEAD_REF master
)

set(VCPKG_BUILD_TYPE release)

file(INSTALL "${SOURCE_PATH}/q_lib/include/q" DESTINATION "${CURRENT_PACKAGES_DIR}/include")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/unofficial-cycfi-q-config.cmake"
    DESTINATION "${CURRENT_PACKAGES_DIR}/share/unofficial-cycfi-q")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE"
    "${SOURCE_PATH}/q_lib/include/q/detail/fast_math.hpp"
)
