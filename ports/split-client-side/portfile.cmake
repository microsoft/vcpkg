if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_STATIC_LIBRARY)
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO splitio/cpp-client
    REF 0198fa0f96c4d277188168993e4e3f0a88733887  # split-client-side-v0.3.1-beta
    SHA512 3b102cf8ec06af714b385cddd3993ed1d09a88bb350d4ffd560952f74da52a6591f1b33f60e75df1ffb1cdfef06d6b154c0a08ac6a00762c71b6e4b84a0cdddd
    HEAD_REF main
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
