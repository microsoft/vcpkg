string(REGEX REPLACE "^([0-9]+)[.]([1-9])\$" "\\1.0\\2" MEDIAINFO_VERSION "${VERSION}")
vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO MediaArea/MediaInfoLib
    REF "v${MEDIAINFO_VERSION}"
    SHA512 b2d47e93c30bff0c5ab91ba1eb52c278e230cc200a8cbcef4a6cfe25c7dca8361245ce76d576a021272c87ca822935eabc23ac2f26b73e932d37a331cadf8364
    HEAD_REF master
    PATCHES
        dependencies.diff
)

vcpkg_find_acquire_program(PKGCONFIG)
set(ENV{PKG_CONFIG} "${PKGCONFIG}")

vcpkg_check_features(OUT_FEATURE_OPTIONS options
    FEATURES
        curl    VCPKG_LOCK_FIND_PACKAGE_CURL
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/Project/CMake"
    OPTIONS
        ${options}
        -DBUILD_BROTLI=0
        -DBUILD_ZENLIB=0
        -DBUILD_ZLIB=0
        -DENABLE_BROTLI=0
        -DCMAKE_REQUIRE_FIND_PACKAGE_PkgConfig=1
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME mediainfolib)
vcpkg_fixup_pkgconfig()
if(NOT VCPKG_BUILD_TYPE AND VCPKG_TARGET_IS_WINDOWS)
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig/libmediainfo.pc" " -lmediainfo" " -lmediainfod")
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE"
    "${SOURCE_PATH}/Source/ThirdParty/aes-gladman/aes.h"
    "${SOURCE_PATH}/Source/ThirdParty/sha1-gladman/sha1.h"
    "${SOURCE_PATH}/Source/ThirdParty/sha2-gladman/sha2.h"
    "${SOURCE_PATH}/Source/ThirdParty/hmac-gladman/hmac.h"
    "${SOURCE_PATH}/Source/ThirdParty/md5/md5.c"
    "${SOURCE_PATH}/Source/ThirdParty/tfsxml/tfsxml.h"
    "${SOURCE_PATH}/Source/ThirdParty/fmt/format.h"
    "${SOURCE_PATH}/Source/ThirdParty/base64/base64.h"
)
