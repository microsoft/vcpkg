vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO dmlc/dmlc-core
    REF 13341857549852a9a86b1894b5ba84c6276ab381
    SHA512 2e5da790922dee4d480c6f1d3bc1372fc78541513a0bae9926ca4520bb170d43a17d0b5f16b8aba80cba416f9eebcf114f59718c579360d3b0c8ca122cf22d22
    HEAD_REF main
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        openmp    ENABLE_OPENMP
)

if(VCPKG_CRT_LINKAGE STREQUAL dynamic)
   set(DMLC_FORCE_SHARED_CRT ON)
else()
   set(DMLC_FORCE_SHARED_CRT OFF)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    DISABLE_PARALLEL_CONFIGURE
    OPTIONS
       -DDMLC_FORCE_SHARED_CRT=${DMLC_FORCE_SHARED_CRT}
       -DUSE_OPENMP=${ENABLE_OPENMP}
)

vcpkg_cmake_install()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/dmlc)

# Handle copyright
file(INSTALL "${SOURCE_PATH}/LICENSE" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}" RENAME copyright)
