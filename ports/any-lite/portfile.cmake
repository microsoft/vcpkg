vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO nonstd-lite/any-lite
    REF "v${VERSION}"
    SHA512 ccd7f2ce197f3197560417ff05ff7a32218b3ae334c80cc2805555ff063978121ad4781ba9e2cdb86fdb541f3e972a25845b3fb2b4225b03092e61b685479178
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DANY_LITE_OPT_BUILD_TESTS=OFF
        -DANY_LITE_OPT_BUILD_EXAMPLES=OFF
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/${PORT})

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug"
    "${CURRENT_PACKAGES_DIR}/lib"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
