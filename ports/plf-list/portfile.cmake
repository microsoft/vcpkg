set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mattreecebentley/plf_list
    REF 2a865d86655b310ceb9fce2589362d9ff6265f67
    SHA512 9388f24c385bec8956a1c6939c6404a8e8a16be7c5e7bde20b0e0f6d3604c7d59016f75a111097c83cdc29b34a6317c03839322b82efefe8f1fb574073082f78
    HEAD_REF master
)

# Do not copy "plf_tools.h" and "plf_tools_undef.h" here - they get installed
# via plf-tools to avoid conflicts other ports of the same maintainer
file(COPY "${SOURCE_PATH}/plf_list.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
)
