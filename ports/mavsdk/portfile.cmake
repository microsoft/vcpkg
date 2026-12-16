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

set(base64_notice [[
cpp/src/mavsdk/core/base64.cpp is René Nyffenegger's base64.cpp, altered by way of
https://stackoverflow.com/a/13935718. Upstream does not carry its notice, reproduced here from
https://github.com/ReneNyffenegger/development_misc/blob/76c2d648fb7b71989a610bd7ca2e37d32b5db6cd/base64/base64.cpp:

base64.cpp and base64.h

Copyright (C) 2004-2008 René Nyffenegger

This source code is provided 'as-is', without any express or implied
warranty. In no event will the author be held liable for any damages
arising from the use of this software.

Permission is granted to anyone to use this software for any purpose,
including commercial applications, and to alter it and redistribute it
freely, subject to the following restrictions:

1. The origin of this source code must not be misrepresented; you must not
   claim that you wrote the original source code. If you use this source code
   in a product, an acknowledgment in the product documentation would be
   appreciated but is not required.

2. Altered source versions must be plainly marked as such, and must not be
   misrepresented as being the original source code.

3. This notice may not be removed or altered from any source distribution.

René Nyffenegger rene.nyffenegger@adp-gmbh.ch]])

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
        "${SOURCE_PATH}/cpp/src/mavsdk/core/px4_custom_mode.hpp"
        "${SOURCE_PATH}/cpp/src/mavsdk/plugins/calibration/calibration_messages.hpp"
    COMMENT
        "cpp/src/mavsdk/core/timesync.cpp credits MAVROS; the upstream source is Copyright 2014,2015,2016,2017,2021 Vladimir Ermakov, M.H.Kabir. MAVROS offers a BSD-3-Clause option: https://github.com/mavlink/mavros/blob/97314e865f5d0affe9354ac847a73f66527955f2/LICENSE-BSD.txt (copyright 2013-2021 Vladimir Ermakov); see also https://github.com/mavlink/mavros/blob/97314e865f5d0affe9354ac847a73f66527955f2/mavros/src/plugins/sys_time.cpp.\n\n${base64_notice}"
)
