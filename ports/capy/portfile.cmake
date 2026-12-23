vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO cppalliance/capy
    REF 41298876bbe8f520ede7f9f7170ff239a92d8b72
    SHA512 f7e34490e71ffebe2e8917be05bbdef2dcbafa12dae7b7505663a15205b6d9af80dae5d23ad0615a2f5d6c68c8edef7c5259f665128271c0f07ad94536fcec00
    HEAD_REF develop
    PATCHES
        omit-test-harness.patch
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBOOST_CAPY_BUILD_TESTS=OFF
        -DBOOST_CAPY_BUILD_EXAMPLES=OFF
        -DBOOST_CAPY_BUILD_BENCH=OFF
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(
    PACKAGE_NAME boost_capy
    CONFIG_PATH lib/cmake/boost_capy
)
vcpkg_replace_string(
    "${CURRENT_PACKAGES_DIR}/share/boost_capy/boost_capy-config.cmake"
    "include(\"\${CMAKE_CURRENT_LIST_DIR}/boost_capy-targets.cmake\")"
    "include(CMakeFindDependencyMacro)\nfind_dependency(Threads)\ninclude(\"\${CMAKE_CURRENT_LIST_DIR}/boost_capy-targets.cmake\")"
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(
    FILE_LIST "${SOURCE_PATH}/LICENSE_1_0.txt"
)
