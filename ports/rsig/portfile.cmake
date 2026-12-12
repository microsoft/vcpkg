vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO rioki/rsig
    REF v0.3.0
    SHA512 8e85616f426b050290ee9c8a65f3a92cf0016538f57175c5b633f12c4833a983d30b1069fb3a6346fa5a11723cc44663c8486aa8419d44437548ba96ebcced86
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/rsig)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug" "${CURRENT_PACKAGES_DIR}/lib")
file(REMOVE "${CURRENT_PACKAGES_DIR}/share/${PORT}/LICENSE.txt")

file(COPY "${CURRENT_PORT_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
