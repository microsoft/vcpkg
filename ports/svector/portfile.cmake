set(VCPKG_BUILD_TYPE release) # header-only

# The header static_asserts a little endian target. A header-only install compiles nothing, so
# without this it would succeed and only fail later in the consumer's build.
if(VCPKG_TARGET_ARCHITECTURE STREQUAL "s390x")
    message(FATAL_ERROR "${PORT} requires a little endian target, and s390x is big endian.")
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO martinus/svector
    REF "v${VERSION}"
    SHA512 63c2ba9a8c525878901d551f4bb0cb135a71156b34d40e5fabd0c3170ddd32cae26de7b00d08a569083291964b1adbbc956e13c7b8f9390ff3065b7adb41ddb2
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/svector)
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
