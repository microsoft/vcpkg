vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/kfilemetadata
    REF "v${VERSION}"
    SHA512 b3328664afce6f3069fb69f1c503c639f01bd3be4e55bfb10d26f1c6436112568e72684879ee34edaec7b2d21e587dea36de8723f0b3c2d43f75a979763a36e6
    HEAD_REF master
    PATCHES
        fix-ffmpeg-windows.patch
        fix-static-dependencies.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        archive      CMAKE_REQUIRE_FIND_PACKAGE_KF6Archive
        exiv2        CMAKE_REQUIRE_FIND_PACKAGE_LibExiv2
        ffmpeg       CMAKE_REQUIRE_FIND_PACKAGE_FFmpeg
        pdf          CMAKE_REQUIRE_FIND_PACKAGE_Poppler
        taglib       CMAKE_REQUIRE_FIND_PACKAGE_Taglib
    INVERTED_FEATURES
        archive      CMAKE_DISABLE_FIND_PACKAGE_KF6Archive
        exiv2        CMAKE_DISABLE_FIND_PACKAGE_LibExiv2
        ffmpeg       CMAKE_DISABLE_FIND_PACKAGE_FFmpeg
        pdf          CMAKE_DISABLE_FIND_PACKAGE_Poppler
        taglib       CMAKE_DISABLE_FIND_PACKAGE_Taglib
        translations KF_SKIP_PO_PROCESSING
)

if("exiv2" IN_LIST FEATURES OR "ffmpeg" IN_LIST FEATURES OR "pdf" IN_LIST FEATURES OR "taglib" IN_LIST FEATURES)
    # The find modules get the versions, and exiv2 its link libraries, from pkg-config
    vcpkg_find_acquire_program(PKGCONFIG)
    set(ENV{PKG_CONFIG} "${PKGCONFIG}")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_EPub=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_QMobipocket6=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_libappimage=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_KF6Config=ON
        -DKDE_INSTALL_QTPLUGINDIR=Qt6/plugins
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6filemetadata CONFIG_PATH lib/cmake/KF6FileMetaData)
vcpkg_copy_pdbs()
if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    vcpkg_clean_executables_in_bin(FILE_NAMES kfilemetadata_dump6)
    # Static extractor and writer plugins are neither exported nor loadable
    file(REMOVE_RECURSE
        "${CURRENT_PACKAGES_DIR}/Qt6"
        "${CURRENT_PACKAGES_DIR}/debug/Qt6"
    )
else()
    vcpkg_copy_tools(TOOL_NAMES kfilemetadata_dump6 AUTO_CLEAN)

    # Without [Paths] Qt would look for the plugins next to the tool
    file(WRITE "${CURRENT_PACKAGES_DIR}/tools/${PORT}/qt.conf" [[
[Paths]
Prefix = ../..
Plugins = Qt6/plugins
Data = share
]])
endif()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
