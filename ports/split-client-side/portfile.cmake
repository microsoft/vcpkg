if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_STATIC_LIBRARY)
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO splitio/cpp-client
    REF 7e98713bf45c3191539d6d4bfb64ecb35f87a39a  # split-client-side-v0.3.0-beta
    SHA512 3ef6f87660ca9ab87ca262a8bd238539705860d7586f36aab531931ced7949c2790974fdaf19ed585b8bb97aa1274fdbf968023ddb7e7d7fb826abc7ac8c75da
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
