set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO avaneev/lzav
    REF "${VERSION}"
    SHA512 a439c6d2dfd40278b746997e87e73dcbe91dd1a88537cd94373fb35b205ae9812e711d6c156c06373b6a9455540c1e1df3688b8a67d073f14cb7c0b3fcb36610
    HEAD_REF main
)

file(COPY "${SOURCE_PATH}/lzav.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
)
