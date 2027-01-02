vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO sinojelly/mockcpp
    REF e8d8b8fa25830b7f6b94281c5c5aee67ee87836f
    SHA512 5a142269db25a341bd358fb956054efcaec5910c9990780ff4b04cc9db179fe709418e0204365ef6360dab95faa538b5b3351aeebef51ff1d40e8245534bcdb9
    HEAD_REF master
    PATCHES
        fix-msvc-stdint-shadowing.patch
)

# Upstream hardcodes -std=c++11, which conflicts with vcpkg's C++ standard selection.
vcpkg_replace_string(
    "${SOURCE_PATH}/src/CMakeLists.txt"
    "ADD_DEFINITIONS(-std=c++11)"
    "ADD_DEFINITIONS(-std=c++17)
    SET(CMAKE_CXX_STANDARD 17)
    SET(CMAKE_CXX_STANDARD_REQUIRED ON)"
)

# Upstream requires a Python3 interpreter for its header generators at configure/build time.
vcpkg_find_acquire_program(PYTHON3)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DMOCKCPP_XUNIT=gtest
        "-DMOCKCPP_XUNIT_HOME=${CURRENT_INSTALLED_DIR}"
        "-DPython3_EXECUTABLE=${PYTHON3}"
)

vcpkg_cmake_build()
vcpkg_cmake_install()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
