set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO avaneev/lzav
    REF "${VERSION}"
    SHA512 9de47ba520c32aa8e2b8b299a0faf2cbe97fe9f2b52f7a2debea6b9e583bb39adf06c40f40b840fb71945a2426c5999fc7dae9dbe232c6d1f557152628d23e77
    HEAD_REF main
)

file(COPY "${SOURCE_PATH}/lzav.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
)
