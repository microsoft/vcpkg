if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_STATIC_LIBRARY)
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mavlink/libevents
    REF 0ef305faa4cffdb09f01ca862ebfc108b7ff0cd5
    SHA512 4e6fae04dc872afb3c062e1d6aa240b0ccbf4968941b84beff6f0fbfc410cd3fdf14947e0d830dc5ba0a18d04f8e82324b78f3028f9e9ffbf4cfd5825cb5d068
    HEAD_REF main
    PATCHES
        devendor-nlohmann-json.patch
)
file(REMOVE_RECURSE "${SOURCE_PATH}/libs/cpp/parse/nlohmann")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/libs/cpp"
    OPTIONS
        -DENABLE_TESTING=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME libevents CONFIG_PATH lib/cmake/libevents)

file(INSTALL "${SOURCE_PATH}/libs/cpp/generated/events_generated.h"
    DESTINATION "${CURRENT_PACKAGES_DIR}/include/libevents/generated"
)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
