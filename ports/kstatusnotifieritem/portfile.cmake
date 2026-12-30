vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/kstatusnotifieritem
    REF "v${VERSION}"
    SHA512 539a1225814e1bc9b32abf316830919399c03f39710d1b975daaeac7ebae40863928df540af9fa509534af603c5c5abe42c7028a2d6893e54b6c897a250288d4
    HEAD_REF master
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    INVERTED_FEATURES
        translations KF_SKIP_PO_PROCESSING
)

if(VCPKG_TARGET_IS_LINUX OR VCPKG_TARGET_IS_BSD)
    list(APPEND FEATURE_OPTIONS -DUSE_DBUS=ON -DWITHOUT_X11=OFF -DCMAKE_REQUIRE_FIND_PACKAGE_X11=ON)
else()
    list(APPEND FEATURE_OPTIONS -DUSE_DBUS=OFF)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DBUILD_PYTHON_BINDINGS=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6statusnotifieritem CONFIG_PATH lib/cmake/KF6StatusNotifierItem)
vcpkg_copy_pdbs()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
# ecm_create_qm_loader() compiles ECM's BSD-3-Clause ECMQmLoader.cpp.in into the library
list(APPEND LICENSE_FILES "${CMAKE_CURRENT_LIST_DIR}/ECMQmLoader-copyright.txt")
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
