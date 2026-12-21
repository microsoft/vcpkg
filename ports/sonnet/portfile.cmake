vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/sonnet
    REF "v${VERSION}"
    SHA512 e0f1854b2d1369162dfcefe01820b022edcf8f770abced9b6ce78bb155f988c462f9ee83df7961149ba6d35d49a4ee3c2f7b9d7e964c1c03c58882aac73f7c95
    HEAD_REF master
    PATCHES
        use-given-parsetrigrams.patch
        export-qml-modules.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        designerplugin BUILD_DESIGNERPLUGIN
        hunspell       CMAKE_REQUIRE_FIND_PACKAGE_HUNSPELL
        qml            SONNET_USE_QML
    INVERTED_FEATURES
        hunspell       CMAKE_DISABLE_FIND_PACKAGE_HUNSPELL
        translations   KF_SKIP_PO_PROCESSING
)

if("hunspell" IN_LIST FEATURES)
    # FindHUNSPELL.cmake gets the version from pkg-config, to select the hunspell API
    vcpkg_find_acquire_program(PKGCONFIG)
    set(ENV{PKG_CONFIG} "${PKGCONFIG}")
elseif(NOT VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_OSX)
    list(APPEND FEATURE_OPTIONS -DSONNET_NO_BACKENDS=ON)
endif()

# parsetrigrams generates the trigrams used to guess the language.
# The host executable is passed whenever the triplet is different from the host one, not just when
# crosscompiling.
set(install_options "")
if(VCPKG_CROSSCOMPILING)
    list(APPEND FEATURE_OPTIONS "-DPARSETRIGRAMS_EXECUTABLE=${CURRENT_HOST_INSTALLED_DIR}/tools/${PORT}/parsetrigrams6${VCPKG_HOST_EXECUTABLE_SUFFIX}")
else()
    set(install_options ADD_BIN_TO_PATH)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_ASPELL=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_HSPELL=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_VOIKKO=ON
        -DKDE_INSTALL_QTPLUGINDIR=Qt6/plugins
        -DKDE_INSTALL_QMLDIR=Qt6/qml
        ${FEATURE_OPTIONS}
    MAYBE_UNUSED_VARIABLES
        SONNET_NO_BACKENDS
)

vcpkg_cmake_install(${install_options})
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6sonnet CONFIG_PATH lib/cmake/KF6Sonnet)

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static" AND "qml" IN_LIST FEATURES AND NOT VCPKG_BUILD_TYPE)
    # The static QML module objects are installed in the QML directory, debug/Qt6/qml for the debug build
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/share/kf6sonnet/KF6SonnetTargets-debug.cmake"
        [[${_IMPORT_PREFIX}/Qt6/qml/]]
        [[${_IMPORT_PREFIX}/debug/Qt6/qml/]]
    )
endif()


if(NOT VCPKG_CROSSCOMPILING)
    vcpkg_copy_tools(TOOL_NAMES parsetrigrams6 AUTO_CLEAN)
endif()

vcpkg_copy_pdbs()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
