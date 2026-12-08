vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO jgaeddert/liquid-dsp
    REF "v${VERSION}"
    SHA512 4cc0c0cf88468007ce23b6a5e1b614cd7089b965a4d0e378a19b2c6e00d6571e88e3ad8628b80492b002ceb70dd603c9ca00af494c90f4b831ce9e3c6de062d5
    HEAD_REF master
)

vcpkg_replace_string("${SOURCE_PATH}/CMakeLists.txt"
    [[set(INCLUDE_INSTALL_DIR ${CMAKE_INSTALL_INCLUDEDIR}/${LIBNAME})]]
    [[set(INCLUDE_INSTALL_DIR ${CMAKE_INSTALL_INCLUDEDIR}/liquid)]]
)
vcpkg_replace_string("${SOURCE_PATH}/cmake/Config.cmake.in" "@PROJECT_NAME@Targets.cmake" "@LIBNAME@Targets.cmake")
vcpkg_replace_string("${SOURCE_PATH}/cmake/liquid-dsp.pc.in" "-l@LIBNAME@" "-lliquid")

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    set(BUILD_SHARED_LIBS OFF)
    set(BUILD_STATIC_LIBS ON)
    set(package_name liquid-static)
else()
    set(BUILD_SHARED_LIBS ON)
    set(BUILD_STATIC_LIBS OFF)
    set(package_name liquid)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_EXAMPLES=OFF
        -DBUILD_AUTOTESTS=OFF
        -DBUILD_BENCHMARKS=OFF
        -DBUILD_SANDBOX=OFF
        -DENABLE_TIMESTAMPS=OFF
        -DBUILD_DOC=OFF
        -DCOVERAGE=OFF
        -DFIND_FFTW=OFF
        -DBUILD_SHARED_LIBS=${BUILD_SHARED_LIBS}
        -DBUILD_STATIC_LIBS=${BUILD_STATIC_LIBS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME "${package_name}" CONFIG_PATH "lib/cmake/${package_name}")
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
