vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/alkimia
    REF "v${VERSION}"
    SHA512 8b9691058d1180294b8130f4f62fa32aa1040fe0af4f42ac1b41ae1dc526f3b2365f2a6175ea720f93b1eac7a5d46908b9655c8efa77d36d5f17595f24a7adcd
    HEAD_REF master
    PATCHES
        no-ecm-find-modules.patch
        no-qt-test-helper.patch
        no-static-multimedia-plugins.patch
        export-web-backend-define.patch
)
# Only used by the Qt 4 build, and a Qt WebEngine test helper replaced by no-qt-test-helper.patch
file(REMOVE_RECURSE "${SOURCE_PATH}/3rdparty")

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        tools       BUILD_TOOLS
        webengine   BUILD_WITH_WEBENGINE
    INVERTED_FEATURES
        translations KF_SKIP_PO_PROCESSING
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_WITH_QT6=ON
        -DBUILD_TESTING=OFF
        -DBUILD_WITH_WEBKIT=OFF
        -DBUILD_APPLETS=OFF
        -DKDE_INSTALL_BUNDLEDIR=bin
        -DQML_INSTALL_DIR=Qt6/qml
        -DCMAKE_DISABLE_FIND_PACKAGE_Doxygen=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Git=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_MPIR=ON
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/LibAlkimia6-8.2 PACKAGE_NAME libalkimia6)
vcpkg_fixup_pkgconfig()

if("tools" IN_LIST FEATURES)
    vcpkg_copy_tools(TOOL_NAMES onlinequoteseditor6 AUTO_CLEAN)

    # Without [Paths] Qt would look for the plugins next to the tools
    file(WRITE "${CURRENT_PACKAGES_DIR}/tools/${PORT}/qt.conf" [[
[Paths]
Prefix = ../..
Plugins = Qt6/plugins
Qml2Imports = Qt6/qml
Data = share/Qt6
LibraryExecutables = tools/Qt6/bin
]])
endif()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

# gdb pretty printers
file(GLOB gdb_printers "${CURRENT_PACKAGES_DIR}/bin/*-gdb.py" "${CURRENT_PACKAGES_DIR}/debug/bin/*-gdb.py")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/share/gdb" ${gdb_printers})
if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/bin" "${CURRENT_PACKAGES_DIR}/debug/bin")
endif()

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
