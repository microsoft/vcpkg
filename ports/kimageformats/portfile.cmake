set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/kimageformats
    REF "v${VERSION}"
    SHA512 42ef75948cdeda30be45a5c563f309482161df84d784e7dcc01747f3837ef8791150744f282766368bee1716515a1b1571d5dabc54d0e27ed7205f51709264bd
    HEAD_REF master
    PATCHES
        use-system-bcdec.patch
)
file(REMOVE "${SOURCE_PATH}/src/imageformats/bcdec.h" "${SOURCE_PATH}/src/imageformats/bcdec.h.license")

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        jp2     KIMAGEFORMATS_JP2
        jxl     KIMAGEFORMATS_JXL
    INVERTED_FEATURES
        avif    CMAKE_DISABLE_FIND_PACKAGE_libavif
        eps     CMAKE_DISABLE_FIND_PACKAGE_Qt6PrintSupport
        exr     CMAKE_DISABLE_FIND_PACKAGE_OpenEXR
        kra     CMAKE_DISABLE_FIND_PACKAGE_KF6Archive
        raw     CMAKE_DISABLE_FIND_PACKAGE_libraw
        raw     CMAKE_DISABLE_FIND_PACKAGE_LibRaw
)

if("jxl" IN_LIST FEATURES)
    vcpkg_find_acquire_program(PKGCONFIG)
    list(APPEND FEATURE_OPTIONS "-DPKG_CONFIG_EXECUTABLE=${PKGCONFIG}")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DKIMAGEFORMATS_HEIF=OFF
        -DKIMAGEFORMATS_ENABLE_JXR=OFF
        -DKDE_INSTALL_QTPLUGINDIR=Qt6/plugins
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()

# Upstream skips the plugins whose libraries are not found
foreach(plugin IN ITEMS avif eps exr jp2 jxl kra raw)
    if(plugin IN_LIST FEATURES)
        file(GLOB plugin_files "${CURRENT_PACKAGES_DIR}/Qt6/plugins/imageformats/*kimg_${plugin}*")
        if(NOT plugin_files)
            message(FATAL_ERROR "The kimg_${plugin} plugin was not built")
        endif()
    endif()
endforeach()

vcpkg_cmake_config_fixup(PACKAGE_NAME kf6imageformats CONFIG_PATH lib/cmake/KF6ImageFormats)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib" "${CURRENT_PACKAGES_DIR}/debug/lib")

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
