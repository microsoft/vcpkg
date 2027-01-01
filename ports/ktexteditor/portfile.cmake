vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/ktexteditor
    REF "v${VERSION}"
    SHA512 4665ed030ce086fd45c8f16bd8a1268b816db3d4862f98d9f1058e553efeade06ee36e5f7807cb7e6f557bee57281351ac6ccb490a98c429312e9d0cd2baff54
    HEAD_REF master
    PATCHES
        fix-static-dependencies.patch
        no-ecm-find-modules.patch
        init-static-resources.patch
        static-accessible-factory.patch
        no-static-multimedia-plugins.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    INVERTED_FEATURES
        translations KF_SKIP_PO_PROCESSING
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        # The KAuth helper for editing system files is only found at its build-time install path
        -DENABLE_KAUTH=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_EditorConfig=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        -DKDE_INSTALL_BUNDLEDIR=bin
        -DKDE_INSTALL_QTPLUGINDIR=Qt6/plugins
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6texteditor CONFIG_PATH lib/cmake/KF6TextEditor)
vcpkg_copy_pdbs()
vcpkg_copy_tools(TOOL_NAMES ktexteditor-script-tester6 AUTO_CLEAN)

# Without [Paths] Qt would look for the plugins next to the tools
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

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
