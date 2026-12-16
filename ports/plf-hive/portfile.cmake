set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mattreecebentley/plf_hive
    REF 5bdd842b73ec47168e05b79a2a189d6f1a559c0e
    SHA512 e16a581202e004baf816f323d7a3a81c2150cf8c219d23ff35af0012db14c82b6d4668f369fec7d9c2dfcd67523e8de41673dc0ba2a16b9e1c0975785f144af4
    HEAD_REF main
)

file(COPY "${SOURCE_PATH}/plf_hive.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
)
