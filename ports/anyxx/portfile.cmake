vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO bitfactory-software/anyxx
    REF "${VERSION}"
    SHA512 437bbc4f4be70384cb9f1b34e3d2b8633e755ecb385df21541a935218a5ec0d265575b9b2dcd28847b5bc645529732872c16a00cfcd06cdef67e4f0d58f436c8
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -Danyxx_ENABLE_CLANG_TIDY=OFF
        -Danyxx_ENABLE_CPPCHECK=OFF
        -Danyxx_ENABLE_CACHE=OFF)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(PACKAGE_NAME "anyxx")

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
