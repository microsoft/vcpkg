vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/kdoctools
    REF "v${VERSION}"
    SHA512 51c0eb591fb25c7c5b10a12f013c4ef586708a57e710b51e9443ce24308382322e6f44a8d9ca437734e4c590d8381d7a935d9106aaad375724231019898a5b34
    HEAD_REF master
    PATCHES
        relocatable-install-dirs.patch
        use-installed-data.patch
        relative-xmllint.patch
)

# Prevent KDEClangFormat from writing to source effectively blocking parallel configure
file(WRITE "${SOURCE_PATH}/.clang-format" "DisableFormat: true\nSortIncludes: false\n")

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    INVERTED_FEATURES
        translations CMAKE_DISABLE_FIND_PACKAGE_KF6I18n
)

# The tools run at build time: kdoctools' own documentation and the DocBook localization
if(VCPKG_CROSSCOMPILING)
    set(host_tools "${CURRENT_HOST_INSTALLED_DIR}/tools/${PORT}")
    list(APPEND FEATURE_OPTIONS
        "-DMEINPROC6_EXECUTABLE=${host_tools}/meinproc6${VCPKG_HOST_EXECUTABLE_SUFFIX}"
        "-DDOCBOOKL10NHELPER_EXECUTABLE=${host_tools}/docbookl10nhelper${VCPKG_HOST_EXECUTABLE_SUFFIX}"
        "-DCHECKXML6_EXECUTABLE=${host_tools}/checkXML6${VCPKG_HOST_EXECUTABLE_SUFFIX}"
    )
endif()

# meinproc6 runs xmllint: it is found next to the tools (tools/libxml2), or in PATH while building
vcpkg_add_to_path(PREPEND "${CURRENT_HOST_INSTALLED_DIR}/tools/libxml2")

set(dtd_dir "share/xml/docbook/schema/dtd/4.5")
set(xsl_dir "share/xml/docbook/stylesheet/docbook-xsl")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
        -DINSTALL_INTERNAL_TOOLS=ON
        -DRELOCATABLE_DOCBOOK_FILES=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        "-DLIBXML2_XMLLINT_EXECUTABLE=../libxml2/xmllint${VCPKG_TARGET_EXECUTABLE_SUFFIX}"
        # DocBook is found in the installed tree, the relative paths are computed for the package
        "-Dsearched_dir=${CURRENT_INSTALLED_DIR}/${dtd_dir}"
        "-DDocBookXSL_DIR=${CURRENT_INSTALLED_DIR}/${xsl_dir}"
        "-DDocBookXML4_DTD_INSTALL_DIR=${dtd_dir}"
        "-DDocBookXSL_INSTALL_DIR=${xsl_dir}"
        ${FEATURE_OPTIONS}
    MAYBE_UNUSED_VARIABLES
        CHECKXML6_EXECUTABLE
        DOCBOOKL10NHELPER_EXECUTABLE
        MEINPROC6_EXECUTABLE
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6doctools CONFIG_PATH lib/cmake/KF6DocTools)

# The host tooling targets are searched in ${KF6_HOST_TOOLING}/KF6DocTools, vcpkg installs them in share/kf6doctools
vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/share/kf6doctools/KF6DocToolsConfig.cmake"
    "KF6DocTools/KF6DocToolsToolsTargets.cmake"
    "kf6doctools/KF6DocToolsToolsTargets.cmake"
)

vcpkg_copy_pdbs()
vcpkg_copy_tools(TOOL_NAMES meinproc6 checkXML6 docbookl10nhelper AUTO_CLEAN)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
list(FILTER LICENSE_FILES EXCLUDE REGEX "/CC0-1\\.0\\.txt$")
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES})
