vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO naonao7k7k-cloud/multichain-address-cpp
    REF "v${VERSION}"
    SHA512 7c28044f271217cdd2ab718f9ca4c63223fb0e71ada06382c0f37ed05ca4a6542ee9c8df65399181d85e4ca73e1ee0bad80260e0349b1ba8ba9bfe743b54bcc0
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(CONFIG_PATH share/cmake/multichain-address-cpp)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
