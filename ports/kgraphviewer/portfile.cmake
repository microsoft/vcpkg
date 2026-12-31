vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)

vcpkg_download_distfile(ARCHIVE
    URLS "https://download.kde.org/stable/release-service/${VERSION}/src/kgraphviewer-${VERSION}.tar.xz"
    FILENAME "kgraphviewer-${VERSION}.tar.xz"
    SHA512 85b75036ea543f97edb0dc5e29c66b8d35b7b040563dde37210278050cb56c3da9774ae74620f7bcaca794c4076482559da35cd2e71a933bf3c1a5a9162be412
)
vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    PATCHES
        fix-dbus-link.patch
        fix-windows-exports.patch
        fix-interface-qt-core.patch
        use-graphviz-config.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    INVERTED_FEATURES
        translations KF_SKIP_PO_PROCESSING
)

# Used by FindGraphviz.cmake
vcpkg_find_acquire_program(PKGCONFIG)
set(ENV{PKG_CONFIG} "${PKGCONFIG}")

if(VCPKG_CROSSCOMPILING)
    # Use kconfig_compiler from the host
    list(APPEND CROSS_OPTIONS
        "-DKF6_HOST_TOOLING=${CURRENT_HOST_INSTALLED_DIR}/share"
        "-DKCONFIGCOMPILER_PATH=${CURRENT_HOST_INSTALLED_DIR}/share/kf6config/KF6ConfigCompilerTargets.cmake"
    )
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${CROSS_OPTIONS}
        -DBUILD_TESTING=OFF
        -DKDE_INSTALL_BUNDLEDIR=bin
        -DKDE_INSTALL_QTPLUGINDIR=Qt6/plugins
        -DCMAKE_DISABLE_FIND_PACKAGE_KF6DocTools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_DOT=ON
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kgraphviewerpart CONFIG_PATH lib/cmake/KGraphViewerPart)
vcpkg_copy_pdbs()
vcpkg_copy_tools(TOOL_NAMES kgraphviewer AUTO_CLEAN)

# Without [Paths] Qt would look for the plugins (including the KGraphViewer part) next to the tool
file(WRITE "${CURRENT_PACKAGES_DIR}/tools/${PORT}/qt.conf" [[
[Paths]
Prefix = ../..
Plugins = Qt6/plugins
Qml2Imports = Qt6/qml
Data = share
]])

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(
    FILE_LIST "${SOURCE_PATH}/COPYING"
    COMMENT "Parts of the KGraphViewer part library are licensed under LGPL-2.0-or-later and LGPL-2.1-or-later, whose full texts are not included in the upstream release. They can be obtained from https://www.gnu.org/licenses/old-licenses/lgpl-2.0.txt and https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt."
)
