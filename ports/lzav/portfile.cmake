set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO avaneev/lzav
    REF "${VERSION}"
    SHA512 f451698e3354017f8ed86e81cd4793fb70903dd1e82d326983df8013927d8816a101807d4ff96f83be68ac158f809add864fb53e159d77bb941cf9f3bd06a5b7
    HEAD_REF main
)

file(COPY "${SOURCE_PATH}/lzav.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
)
