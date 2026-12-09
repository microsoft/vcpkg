vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO cryptopp-modern/cryptopp-modern
    REF "${VERSION}"
    SHA512 e299eb4524763a80effdebc4a6cba5419d00069859b37ce8c19ae95422d8d191507a4c1bab0c60d798c58261594e48f94b66117ce668fb7a6e638e008e5db12e
    HEAD_REF main
)

# Disable ASM on Windows except x64 (only x64 has proper MASM support)
if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_ARCHITECTURE STREQUAL "x64")
    set(CRYPTOPP_DISABLE_ASM ON)
else()
    set(CRYPTOPP_DISABLE_ASM OFF)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DCRYPTOPP_BUILD_SHARED=OFF
        -DCRYPTOPP_BUILD_TESTING=OFF
        -DCRYPTOPP_DISABLE_ASM=${CRYPTOPP_DISABLE_ASM}
        -DCRYPTOPP_INSTALL=ON
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/cryptopp-modern)

vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
