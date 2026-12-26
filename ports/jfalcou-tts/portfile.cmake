set(VCPKG_BUILD_TYPE release) # header-only

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO jfalcou/tts
    REF "v${VERSION}"
    SHA512 0e6c2bdb27a223ad09fc180ac26668c941d0525025e26d25a2392a6cd7ff791c23d5fd01075ac0aa06bf4a6be86cf4705c05c6ab81da0a9ce62e21a2d471e594
    HEAD_REF main
)

vcpkg_from_github(
    OUT_SOURCE_PATH COPACABANA_SOURCE_PATH
    REPO jfalcou/copacabana
    REF d055131cbcc563e502321991b590d6682c6a8b3c
    SHA512 050bb842be393d10102c2e88aa797cfacd15fb12be8ee084ddcef2d9c94ef8c76899794e7288ce54f729bd922bbc9afd9aef2cb713679d7e4e20451afe4ca370
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DCOPACABANA_SOURCE_DIR=${COPACABANA_SOURCE_PATH}"
        -DTTS_EXTERNAL_DEPENDENCIES=ON
        -DTTS_BUILD_TEST=OFF
        -DTTS_BUILD_DOCUMENTATION=OFF
        -DTTS_ENABLE_SANITIZERS=OFF
        -DTTS_ENABLE_COVERAGE=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Python=ON
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME tts)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/share/doc")

vcpkg_install_copyright(
    COMMENT "The installed tts-config.cmake includes content Copyright Copacabana Project Contributors."
    FILE_LIST "${SOURCE_PATH}/LICENSE.md" "${COPACABANA_SOURCE_PATH}/LICENSE"
)
