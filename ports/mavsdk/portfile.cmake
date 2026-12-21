vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mavlink/MAVSDK
    REF "v${VERSION}"
    SHA512 81bbfb2d4256ca0a26c0d20d7728cb36b94d768c0fbc5cb2c904038957accfa392fedb9b264dc4061cbf91f68b1abbd8e0b6e3610dd9835d032a03dd0e658ad6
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

set(base64_notice [[
cpp/src/mavsdk/core/base64.cpp is René Nyffenegger's base64.cpp, altered by way of
https://stackoverflow.com/a/13935718. Upstream does not carry its notice; see
https://github.com/ReneNyffenegger/development_misc/blob/76c2d648fb7b71989a610bd7ca2e37d32b5db6cd/base64/base64.cpp
for the authoritative notice.]])

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
        "${SOURCE_PATH}/cpp/src/mavsdk/core/px4_custom_mode.hpp"
        "${SOURCE_PATH}/cpp/src/mavsdk/plugins/calibration/calibration_messages.hpp"
    COMMENT
        "cpp/src/mavsdk/core/timesync.cpp credits MAVROS; the upstream source is Copyright 2014,2015,2016,2017,2021 Vladimir Ermakov, M.H.Kabir. MAVROS offers a BSD-3-Clause option: https://github.com/mavlink/mavros/blob/97314e865f5d0affe9354ac847a73f66527955f2/LICENSE-BSD.txt (copyright 2013-2021 Vladimir Ermakov); see also https://github.com/mavlink/mavros/blob/97314e865f5d0affe9354ac847a73f66527955f2/mavros/src/plugins/sys_time.cpp.\n\n${base64_notice}"
)
