vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mavlink/MAVSDK
    REF "v${VERSION}"
    SHA512 5ed64f83e134aca24d635cb74ed6ea456c908d3d80c4dd509be4f44130cf45bd41fd982345bf7585fc720d8a7197ae7952977dc97b4479f0671affb124ab4933
    HEAD_REF main
    PATCHES
        no-mavlink-headers-copy.patch
        pkgconfig-static-libs.patch
        remove-picosha2.patch
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    INVERTED_FEATURES
        curl BUILD_WITHOUT_CURL
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/cpp"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DSUPERBUILD=OFF
        -DBUILD_MAVSDK_SERVER=OFF
        -DBUILD_TESTING=OFF
        -DCCACHE=OFF
        "-DMAVSDK_VERSION=v${VERSION}"
        "-DMAVLINK_XML_PATH=${CURRENT_INSTALLED_DIR}/share/mavlink/message_definitions/v1.0"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/MAVSDK)
if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_MINGW AND (NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "debug"))
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig/mavsdk.pc" "-lmavsdk" "-lmavsdkd")
endif()
vcpkg_fixup_pkgconfig()
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

set(copyright_files "${SOURCE_PATH}/LICENSE.md")
foreach(source IN ITEMS core/px4_custom_mode.hpp plugins/calibration/calibration_messages.hpp)
    file(READ "${SOURCE_PATH}/cpp/src/mavsdk/${source}" notice)
    string(REGEX MATCH "Copyright [^\n]* PX4 Development Team.*" notice "${notice}")
    if(NOT notice)
        message(FATAL_ERROR "Could not find the PX4 notice in ${source}")
    endif()
    string(REGEX REPLACE "[ \n*]*[*]/.*" "" notice "${notice}")
    string(REGEX REPLACE "\n [*] ?" "\n" notice "${notice}")
    get_filename_component(name "${source}" NAME)
    file(WRITE "${CURRENT_BUILDTREES_DIR}/${name}" "${notice}\n")
    list(APPEND copyright_files "${CURRENT_BUILDTREES_DIR}/${name}")
endforeach()
vcpkg_install_copyright(FILE_LIST ${copyright_files})
