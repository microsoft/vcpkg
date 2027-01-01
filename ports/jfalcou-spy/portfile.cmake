set(VCPKG_BUILD_TYPE release) # header-only

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO jfalcou/spy
    REF "${VERSION}"
    SHA512 066dd9852d58c1ab8cc8ea1878de605dfbf5d5138beec36b083b68a66499c2c91e17a5eba793009e15c659410a15244763a829f0d1cbedeee0c458eaa11bc7b8
)

vcpkg_from_github(
    OUT_SOURCE_PATH COPACABANA_SOURCE_PATH
    REPO jfalcou/copacabana
    REF v10.1.0
    SHA512 a6f2a3dba48f49bd0439f98e8e218f61cf9ad6822b5561f43f8de68e06f9e50edde347bcf856d74a5aedbd23b9e33db05cde80a435e5ff520ee7277dd96d3dd5
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DCOPACABANA_SOURCE_DIR=${COPACABANA_SOURCE_PATH}"
        -DSPY_EXTERNAL_DEPENDENCIES=ON
        -DSPY_BUILD_TEST=OFF
        -DSPY_BUILD_DOCUMENTATION=OFF
        -DSPY_ENABLE_SANITIZERS=OFF
        -DSPY_ENABLE_COVERAGE=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Python=ON
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME spy)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/share/doc")

vcpkg_install_copyright(
    COMMENT "The installed spy-config.cmake includes content Copyright Copacabana Project Contributors."
    FILE_LIST "${SOURCE_PATH}/LICENSE.md" "${COPACABANA_SOURCE_PATH}/LICENSE"
)
