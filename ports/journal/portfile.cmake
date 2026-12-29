vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO genius-pei/journal-test
    REF "v${VERSION}"
    SHA512 9df83e3e3aac98e4d64106677711f503e21f82e45b8ce670ed809679410550967643e822605e4f719fba6aeb89161af9f4b24919d7dc6509adea1fba27c0e40f
    HEAD_REF main
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(
    PACKAGE_NAME journal
    CONFIG_PATH "lib/cmake/journal"
)

# Header-only: after vcpkg_cmake_config_fixup moved the config from lib/cmake/journal to
# share/journal, lib/ is left empty, which vcpkg's post-build check rejects.
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
