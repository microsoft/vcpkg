vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO basiliscos/cpp-rotor
    REF "v${VERSION}"
    SHA512 c2afe327d1d73ef5e1aaf057317b70f9dc1fd7698fe5e65934b6186d54bf7099ec955580bd112bb283f4b7a84abfab500e9da8342a899b0f9d97e22366f1d306
    HEAD_REF master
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
