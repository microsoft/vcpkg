vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDE/kmime
    REF "v${VERSION}"
    SHA512 6443a20bb5a99ac85008853a61f3054376309d6d8d0d922eb5237fc0515f1537bc05d32ab69abd9fee0bd8049ccdc547019410282d2478183998e48834ba771a
    HEAD_REF master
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
        -DBUILD_FUZZERS=OFF
        -DCMAKE_DISABLE_FIND_PACKAGE_Python3=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_ReuseTool=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Tools=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6ToolsTools=ON
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME kf6mime CONFIG_PATH lib/cmake/KF6Mime)
vcpkg_copy_pdbs()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

file(GLOB LICENSE_FILES "${SOURCE_PATH}/LICENSES/*")
set(COPYRIGHT_OPTIONS "")
if("translations" IN_LIST FEATURES)
    # The translation catalogs state their copyright notices and licenses in their header comments
    file(GLOB_RECURSE catalogs RELATIVE "${SOURCE_PATH}" "${SOURCE_PATH}/poqm/*.po")
    set(notices "")
    foreach(catalog IN LISTS catalogs)
        file(STRINGS "${SOURCE_PATH}/${catalog}" header REGEX "^# " ENCODING UTF-8 LIMIT_INPUT 1024)
        if(header)
            list(JOIN header "\n" header)
            string(APPEND notices "${catalog}:\n${header}\n\n")
        endif()
    endforeach()
    file(WRITE "${CURRENT_BUILDTREES_DIR}/translation-notices.txt" "${notices}")
    list(APPEND LICENSE_FILES "${CURRENT_BUILDTREES_DIR}/translation-notices.txt")

    set(COPYRIGHT_OPTIONS
        COMMENT "Some translation catalogs (ca, ca@valencia, uk) are licensed under (LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL), whose full license texts are not included in the upstream release. They can be obtained from https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt, https://www.gnu.org/licenses/lgpl-3.0.txt, and https://invent.kde.org/frameworks/kcoreaddons/-/raw/master/LICENSES/LicenseRef-KDE-Accepted-LGPL.txt."
    )
endif()
vcpkg_install_copyright(FILE_LIST ${LICENSE_FILES} ${COPYRIGHT_OPTIONS})
