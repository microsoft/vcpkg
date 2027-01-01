set(VCPKG_POLICY_EMPTY_PACKAGE enabled)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO f3d-app/f3d
    REF v3.5.0
    SHA512 da302baff8294af87032d238552f46dbd6ebce04dce2a8ec4711c79398f01d38641b2a8e7da4ab3261c555c6eaf84b73c91e3b100a3a85ef1e1d24b3a654d79e
    HEAD_REF master
)
file(GLOB other "${SOURCE_PATH}/*")
list(REMOVE_ITEM other "${SOURCE_PATH}/examples")
file(REMOVE_RECURSE ${other})

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/examples/plugins/example-plugin"
)
vcpkg_cmake_build()
