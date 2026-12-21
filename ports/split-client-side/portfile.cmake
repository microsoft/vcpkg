if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_STATIC_LIBRARY)
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO splitio/cpp-client
    REF 78a8a363203e1001cf04e4fcbfdc6d1aee5970da  # split-client-side-v0.3.0-beta
    SHA512 0f3915e6e6b82419cf9a7d2dfcc7dcbd2724fe1b03dc947e38f0a819dca58b6b0a7c9629e6289b60025613d2013233b1968195e78958bf85e9a7e30dcb27124f
    HEAD_REF main
    PATCHES
        windows-minmax.patch
)

include("${SOURCE_PATH}/packaging/vcpkg/split_install_component.cmake")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DSPLIT_BUILD_TESTS=OFF
        -DSPLIT_FETCH_DEPENDENCIES=OFF
        -DSPLIT_SERVER_SIDE=OFF
        -DSPLIT_CLIENT_SIDE=ON
        -DSPLIT_WARNINGS_AS_ERRORS=OFF
)

vcpkg_cmake_build()
split_install_component(client_side)

# split-commons owns the shared documentation paths. Keep this port's license without
# introducing a file-ownership conflict between the two packages.
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/share/doc")
vcpkg_cmake_config_fixup(PACKAGE_NAME split-client-side CONFIG_PATH lib/cmake/split-client-side)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
