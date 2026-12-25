vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO google/libphonenumber
    REF "v${VERSION}"
    SHA512 375fb605f7d76b0e798aa28951ebe1d85033c5abf286be20d800849a14e977e42bbe266d4546a63a643f4cd3bbfcf1e29173ad62165522ffcff88c696d20a544
    HEAD_REF master
    PATCHES
        # fix compilation error due to deprecated warnings in protobuf generated files
        disable-werror.patch
        # enable C++17 for abseil and re2
        enable-cpp17.patch
        # https://github.com/google/libphonenumber/pull/4114
        fix-re2-identifiers.patch
        # based on https://github.com/google/libphonenumber/pull/3213 and https://github.com/toge/vcpkg/pull/59
        fix-cmake-dependencies.patch
        # vcpkg-specific: the port sets the build options that the headers need
        fix-public-header-config.patch
        # based on https://github.com/google/libphonenumber/pull/2604
        fix-geocoder-build.patch
        # https://github.com/google/libphonenumber/pull/4130
        fix-unsigned-char-ctype.patch
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        geocoder BUILD_GEOCODER
)

if("geocoder" IN_LIST FEATURES AND VCPKG_CROSSCOMPILING)
    list(APPEND FEATURE_OPTIONS
        "-DGENERATE_GEOCODING_DATA_BIN=${CURRENT_HOST_INSTALLED_DIR}/tools/${PORT}/generate_geocoding_data${VCPKG_HOST_EXECUTABLE_SUFFIX}"
    )
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/cpp"
    OPTIONS
        ${FEATURE_OPTIONS}
        "-DPROTOC_BIN=${CURRENT_HOST_INSTALLED_DIR}/tools/protobuf/protoc${VCPKG_HOST_EXECUTABLE_SUFFIX}"
        -DREGENERATE_METADATA=OFF
        -DUSE_BOOST=ON
        -DUSE_RE2=ON
        # tr1::unordered_map would change the layout of installed headers
        -DUSE_STD_MAP=ON
        -DUSE_PROTOBUF_LITE=ON
        -DBUILD_SHARED_LIBS=OFF
        -DBUILD_TESTING=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/${PORT})

vcpkg_copy_pdbs()

if("geocoder" IN_LIST FEATURES AND NOT VCPKG_CROSSCOMPILING)
    vcpkg_copy_tools(TOOL_NAMES generate_geocoding_data AUTO_CLEAN)
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(
    COMMENT [[
libphonenumber is licensed under Apache-2.0 (LICENSE).
Files derived from Chromium are licensed under BSD-3-Clause (LICENSE.Chromium).
The UTF-8 routines in cpp/src/phonenumbers/utf carry the notice in utf.h. That
notice also names The Go Authors; upstream does not ship their license text,
which is published at https://go.dev/LICENSE.
]]
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
        "${SOURCE_PATH}/LICENSE.Chromium"
        "${SOURCE_PATH}/cpp/src/phonenumbers/utf/utf.h"
)
