vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO buck-yeh/bux
    REF "${VERSION}"
    SHA512 df7f2218169ec0e11de17e5e82bc8cf3b63c8a710286e457d2f02c89c342963bb0446548f8083cba3828b9a987499bfe5fa4d5c0f31b0bdc7dcd113eb8e260cb
    HEAD_REF main
    PATCHES
        android-expand-env.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(INSTALL "${SOURCE_PATH}/LICENSE" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}" RENAME copyright)
