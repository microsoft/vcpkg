vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO bitfactory-software/anyxx
    REF "${VERSION}"
    SHA512 eee1ca00632a59fa4b22f012bdfd659ab606ce0791ece2d8684f4922ca11c6faf42cb39c36c1cc8bbe338f38784f53188dacc70c33e452e59cbfce23e7c74799
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -Danyxx_BUILD_TESTS=OFF
        -Danyxx_ENABLE_CLANG_TIDY=OFF
        -Danyxx_ENABLE_CPPCHECK=OFF
        -Danyxx_ENABLE_CACHE=OFF)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(PACKAGE_NAME "anyxx")

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
