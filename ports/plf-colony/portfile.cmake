set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mattreecebentley/plf_colony
    REF 3cca48e6fd7659186c109aa1f14cb88b21cce123
    SHA512 246ee9f6ad5683d589cb16f17ba50194b3250a6aa22e8a0487212476684a1dea84b22ce9fc4ecb9e0014a156041db219b99c4663e920f74dc255a59febf7bb32
    HEAD_REF master
)

# Do not copy "plf_tools.h" and "plf_tools_undef.h" here - they get installed
# via plf-tools to avoid conflicts other ports of the same maintainer
file(COPY "${SOURCE_PATH}/plf_colony.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
)
