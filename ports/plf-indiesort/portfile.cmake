set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mattreecebentley/plf_indiesort
    REF 7b95107a100a1ce5329459da8f16d5ef934f4162
    SHA512 cedba54216ba4e379ede3ba205cb8a1d48e758219a188704bc3aa89f6adabdc3cb35ee7319d8f7bc8a9e12d97422f1716e2f01c83c91b5ffe5c10d4d4724d015
    HEAD_REF master
)

# Do not copy "plf_tools.h" and "plf_tools_undef.h" here - they get installed
# via plf-tools to avoid conflicts other ports of the same maintainer
file(COPY "${SOURCE_PATH}/plf_indiesort.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
)
