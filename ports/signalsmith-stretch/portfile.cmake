set(VCPKG_BUILD_TYPE release)  # header-only

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Signalsmith-Audio/signalsmith-stretch
    REF "${VERSION}"
    SHA512 1c9fa65a183686be3fd00fd27c8e719ed7ae4b943999830bef9edef2bd5a60acd6c475d71dd52f6bf1debb03a6670e9bb3daedcfa8fa99fc5399f12adbeb0251
    HEAD_REF main
)

file(REMOVE_RECURSE
    "${SOURCE_PATH}/cmd"
    "${SOURCE_PATH}/web"
)

file(INSTALL "${SOURCE_PATH}/signalsmith-stretch.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include/signalsmith-stretch")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
