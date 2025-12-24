vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO luceneplusplus/LucenePlusPlus
    REF 36c2a6ff3e43dc6ae4110714a6ae36fad106b1b5
    SHA512 c39ccbe6b4de6b1c743dfeeefa9a0e2575b66cf3096dfac874fae29d288a100085a6bff7de4294c0bcf17ce40ab9175f5157c0fe74ee49faa79a65771f2a3612
    HEAD_REF master
    PATCHES
        disable-cotire.patch
)

# The ref is a master snapshot after the 3.0.9 tag, required for Boost 1.90+ and C++17 builds.
if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    set(LUCENE_BUILD_SHARED OFF)
else()
    set(LUCENE_BUILD_SHARED ON)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DENABLE_TEST=OFF
        -DENABLE_DEMO=OFF
        -DENABLE_DOCS=OFF
        -DLUCENE_BUILD_SHARED=${LUCENE_BUILD_SHARED}
)

vcpkg_cmake_build()
vcpkg_cmake_install()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_cmake_config_fixup(
    PACKAGE_NAME liblucene++
    CONFIG_PATH lib/cmake/liblucene++
)

vcpkg_cmake_config_fixup(
    PACKAGE_NAME liblucene++-contrib
    CONFIG_PATH lib/cmake/liblucene++-contrib
)

vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/share/doc"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/APACHE.license" "${SOURCE_PATH}/LGPL.license")
