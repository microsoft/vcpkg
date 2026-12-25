set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mattreecebentley/plf_tools
    REF 03a08b6861ab2db491291c2deac207f38e70a2b5
    SHA512 595ecc45e51e33ce64f6d3ebdd5a4d5617c0e1d0ce1db059e3f2226ba11f039fe612e5186559bacfc5c4941cad20bcc2f690aeede264d01a417a386408e680f1
    HEAD_REF main
)

file(
    COPY
        "${SOURCE_PATH}/plf_tools.h"
        "${SOURCE_PATH}/plf_tools_undef.h"
    DESTINATION "${CURRENT_PACKAGES_DIR}/include"
)

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.md"
)
