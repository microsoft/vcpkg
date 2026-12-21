vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO basiliscos/cpp-rotor
    REF "v${VERSION}"
    SHA512 0570a42c417801ae01f04ff08ed9eccba461c74a4a15cfeca3225943d6292eb8344f1b1a0b3bb184c0473a2e3b83e4cd3a07b129f9d64cc3ecd37411066563a2
    HEAD_REF master
    PATCHES
        fix-asio.patch
        fix-cmake-config.patch
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        asio ROTOR_BUILD_ASIO
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DROTOR_BUILD_THREAD=ON
        -DROTOR_BUILD_EV=OFF
        -DROTOR_BUILD_FLTK=OFF
        -DROTOR_BUILD_WX=OFF
        -DROTOR_BUILD_DOC=OFF
        -DROTOR_BUILD_EXAMPLES=OFF
        -DROTOR_BUILD_TESTS=OFF
        -DROTOR_BUILD_THREAD_UNSAFE=OFF
        -DROTOR_DEBUG_DELIVERY=OFF
)
vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(PACKAGE_NAME rotor CONFIG_PATH lib/cmake/rotor)

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/rotor/export.h" "#ifdef ROTOR_STATIC_DEFINE" "#if 1")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/rotor/thread/export.h" "#ifdef ROTOR_THREAD_STATIC_DEFINE" "#if 1")
    if("asio" IN_LIST FEATURES)
        vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/rotor/asio/export.h" "#ifdef ROTOR_ASIO_STATIC_DEFINE" "#if 1")
    endif()
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
