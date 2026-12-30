vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO tonda-kriz/simple-protobuf
    REF 9fd339ecfebe0ec76e4ec2e888e3166c40dd4579
    SHA512 217a3f19f720a3943f90912a49ec95958c7b3a497fdc05e73ca8845a402369277f7cb253aeb5f66828f5659dac1cf2cd0e1fe25680c8d05303172d8cdeda71f1
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DSPB_PROTO_BUILD_TESTS=OFF
        -DSPB_PROTO_BUILD_EXAMPLES=OFF
        -DSPB_PROTO_USE_CLANG_FORMAT=OFF
)
vcpkg_cmake_build()

file(COPY "${SOURCE_PATH}/include/" DESTINATION "${CURRENT_PACKAGES_DIR}/include")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
