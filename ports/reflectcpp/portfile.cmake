vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO munich-data-engineering/reflect-cpp
    REF "v${VERSION}"
    SHA512 69a1f3f83bc4be2d1ae7e39e6d76775d6cdd667b6f231142e0ad67377f64b0e47b3c25dcb14b82612dc0e41f4ce6e4e4c49b93e568ceca6dabdad646a79b1374
    HEAD_REF main
    PATCHES
        msvc-14.52.patch # The parts of https://github.com/munich-data-engineering/reflect-cpp/pull/794 that MSVC 14.52 needs, not released yet
        yas-no-cmake-config.patch # The yas port is header-only and has no CMake config
)

file(REMOVE_RECURSE "${SOURCE_PATH}/include/rfl/thirdparty")

if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_STATIC_LIBRARY)
endif()
string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "dynamic" REFLECTCPP_BUILD_SHARED)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        boost-serialization REFLECTCPP_BOOST_SERIALIZATION
        bson                REFLECTCPP_BSON
        capnproto           REFLECTCPP_CAPNPROTO
        cbor                REFLECTCPP_CBOR
        cereal              REFLECTCPP_CEREAL
        csv                 REFLECTCPP_CSV
        flexbuffers         REFLECTCPP_FLEXBUFFERS
        msgpack             REFLECTCPP_MSGPACK
        parquet             REFLECTCPP_PARQUET
        toml                REFLECTCPP_TOML
        ubjson              REFLECTCPP_UBJSON
        xml                 REFLECTCPP_XML
        yaml                REFLECTCPP_YAML
        yas                 REFLECTCPP_YAS
)

vcpkg_cmake_configure(
    SOURCE_PATH ${SOURCE_PATH}
    OPTIONS
        ${FEATURE_OPTIONS}
        -DCMAKE_DISABLE_FIND_PACKAGE_ament_cmake=ON
        -DREFLECTCPP_BUILD_TESTS=OFF
        -DREFLECTCPP_BUILD_SHARED=${REFLECTCPP_BUILD_SHARED}
        -DREFLECTCPP_USE_BUNDLED_DEPENDENCIES=OFF
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(
    CONFIG_PATH "lib/cmake/${PORT}"
)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
