vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO tonda-kriz/simple-protobuf
    REF v1.1.0
    SHA512 f7259828975bae00f431c26c774c775e11bf6fd55740e5c9f11952ac2c1f1758bc998586a77d4eac9786a5c4a271eb0eabb119beb7eb49c480d8b939b44d67ea
    HEAD_REF master
)

if(VCPKG_TARGET_IS_WINDOWS)
    set(VCPKG_CXX_FLAGS_DEBUG "${VCPKG_CXX_FLAGS_DEBUG} /wd4702")
    set(VCPKG_C_FLAGS_DEBUG "${VCPKG_C_FLAGS_DEBUG} /wd4702")
endif()
vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DSPB_PROTO_BUILD_TESTS=OFF
        -DSPB_PROTO_BUILD_EXAMPLES=OFF
        -DSPB_PROTO_USE_CLANG_FORMAT=OFF
)
vcpkg_cmake_build()

file(GLOB SPB_PROTOC_DIR "${CURRENT_BUILDTREES_DIR}/*-rel/src/spb-proto-compiler")
vcpkg_copy_tools(TOOL_NAMES spb-protoc SEARCH_DIR "${SPB_PROTOC_DIR}" AUTO_CLEAN)

file(COPY "${SOURCE_PATH}/include/" DESTINATION "${CURRENT_PACKAGES_DIR}/include")
vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE"
    "${CMAKE_CURRENT_LIST_DIR}/NOTICE-LLVM.txt"
    "${CMAKE_CURRENT_LIST_DIR}/NOTICE-Bjoern-Hoehrmann.txt"
    "${CMAKE_CURRENT_LIST_DIR}/NOTICE-Google-BSD.txt"
)
