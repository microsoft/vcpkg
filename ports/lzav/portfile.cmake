set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO avaneev/lzav
    REF "${VERSION}"
    SHA512 f9ec6d571a8011acd8ae6a4848ede7e18579e54568fe36d132fdfed9793288361b291e4f3f95e5efe3d9f6d782be8edbd2d54134bbad28e1af7dd5f17d6e2341
    HEAD_REF main
)

file(COPY "${SOURCE_PATH}/lzav.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
)
