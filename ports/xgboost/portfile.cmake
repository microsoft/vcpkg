vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO dmlc/xgboost
    REF "v${VERSION}"
    SHA512 6973459f7f18b3e199ddd7b5ad4bc31d536f6da209f3bd62a2ed5a9b0536b6c61da1b903d6f2c48c52be96b2f2581ef50cbe231b2b8d277a1cb085511a055d9e
    HEAD_REF master
)

vcpkg_from_github(
    OUT_SOURCE_PATH DMLC_SOURCE_PATH
    REPO dmlc/dmlc-core
    REF 13341857549852a9a86b1894b5ba84c6276ab381
    SHA512 2e5da790922dee4d480c6f1d3bc1372fc78541513a0bae9926ca4520bb170d43a17d0b5f16b8aba80cba416f9eebcf114f59718c579360d3b0c8ca122cf22d22
)

file(REMOVE_RECURSE "${SOURCE_PATH}/dmlc-core")
file(COPY "${DMLC_SOURCE_PATH}/" DESTINATION "${SOURCE_PATH}/dmlc-core")

string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "static" BUILD_STATIC_LIB)
string(COMPARE EQUAL "${VCPKG_CRT_LINKAGE}" "dynamic" FORCE_SHARED_CRT)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_STATIC_LIB=${BUILD_STATIC_LIB}
        -DFORCE_SHARED_CRT=${FORCE_SHARED_CRT}
        -DUSE_OPENMP=ON
        -DUSE_CUDA=OFF
        -DGOOGLE_TEST=OFF
        -DBUILD_C_DOC=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/xgboost)
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_copy_pdbs()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
