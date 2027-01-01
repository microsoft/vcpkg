set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mattreecebentley/plf_stack
    REF ec4d35af783ef342ee08a4f6df785cdc52e83cb6
    SHA512 bbc47517b6ce270e0e59d81f5fb5c2ea0205b17c158efd6a7d67506fee73ceb4ba3df42cb42ca9aa20cf82cddfb3f0cf2858322d915443c23670d29dbf2cd243
    HEAD_REF master
)

# Do not copy "plf_tools.h" and "plf_tools_undef.h" here - they get installed
# via plf-tools to avoid conflicts other ports of the same maintainer
file(COPY "${SOURCE_PATH}/plf_stack.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
)
