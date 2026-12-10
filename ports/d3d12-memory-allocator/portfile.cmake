vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO GPUOpen-LibrariesAndSDKs/D3D12MemoryAllocator
    REF "v${VERSION}"
    SHA512 5c3bea8f317acff556ad26635bad5a8f2f3c069e63a089b5a8405a0127a6db979effad5b2e6e411b61a7e70bf58010816c6ea5cd53cd20f8bc5d405f7889d676
    HEAD_REF master
    PATCHES
        0001-build-options.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DD3D12MA_USING_DIRECTX_HEADERS=ON
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME D3D12MemoryAllocator
    CONFIG_PATH share/cmake/D3D12MemoryAllocator/
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt" "${SOURCE_PATH}/NOTICES.txt")
