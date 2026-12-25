set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mattreecebentley/plf_queue
    REF 6e443b4629d04c0bf73954be83a60b0c9694a7a8
    SHA512 414e1a78dc8ebdef2b1b0aee3082372f22f8ab219982a09417337fba4674d1ec0b0c227f045d715be1d6d13459f43662c92a99b109a2c693a6d2c94971e99950
    HEAD_REF main
)

# Do not copy "plf_tools.h" and "plf_tools_undef.h" here - they get installed
# via plf-tools to avoid conflicts other ports of the same maintainer
file(COPY "${SOURCE_PATH}/plf_queue.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
)
