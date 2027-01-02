vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO cryptopp-modern/cryptopp-modern
    REF "${VERSION}"
    SHA512 e299eb4524763a80effdebc4a6cba5419d00069859b37ce8c19ae95422d8d191507a4c1bab0c60d798c58261594e48f94b66117ce668fb7a6e638e008e5db12e
    HEAD_REF main
    PATCHES
        android-use-vcpkg-cpu-features.patch
)

# Disable ASM on ARM Windows where MASM is not used
if(VCPKG_TARGET_IS_WINDOWS AND VCPKG_TARGET_ARCHITECTURE MATCHES "^arm")
    set(CRYPTOPP_DISABLE_ASM ON)
elseif(NOT DEFINED CRYPTOPP_DISABLE_ASM)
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

if(CRYPTOPP_DISABLE_ASM)
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/cryptopp/config_asm.h"
        "// #define CRYPTOPP_DISABLE_ASM 1"
        "#ifndef CRYPTOPP_DISABLE_ASM\n# define CRYPTOPP_DISABLE_ASM 1\n#endif"
    )
endif()

vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(
    FILE_LIST "${SOURCE_PATH}/LICENSE"
    COMMENT "The installed CMake configuration file (cryptopp-modernConfig.cmake) declares SPDX-License-Identifier: BSD-3-Clause, whose full text is not included in the upstream release; see https://opensource.org/licenses/BSD-3-Clause. The CRYPTOGAMS notice in LICENSE (also present in src/mac/poly1305.cpp and ARMv4 assembly sources) references a disclaimer that is not included; see https://www.openssl.org/~appro/cryptogams/."
)
