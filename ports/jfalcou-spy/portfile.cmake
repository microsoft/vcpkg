set(VCPKG_BUILD_TYPE release) # header-only

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO jfalcou/spy
    REF "${VERSION}"
    SHA512 f997d61a73fafecb9af837b92ae9ceee515380852d900fc1778950885fbb62f1121e8923a991500d7380396d847c65e7fd33d41b616b2f66d0234c5a947e0dfd
    PATCHES
        001-fix-build.patch
)

vcpkg_from_github(
    OUT_SOURCE_PATH COPACABANA_SOURCE_PATH
    REPO jfalcou/copacabana
    REF v8.0.0
    SHA512 0144293cac4a7d428079dc81df96dd10e7dde4128dd70d6e24930a60ffba9ef082502d53a13be5d73956901bf6bda4fda2703689a3a39ec374c44cba93444b72
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DCOPACABANA_SOURCE_DIR=${COPACABANA_SOURCE_PATH}"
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
