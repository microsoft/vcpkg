vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KDAB/KDStateMachineEditor
    REF "v${VERSION}"
    SHA512 71f172d0d79dc4ca3284b23680976ae04f366ac235bf836b94156fa374dd4ad818f5f5b1799535c6cbfd0dde1fe6add79824e06563be43ccb4e0c31e06a74f61
    HEAD_REF master
    PATCHES
        fix-qt-integration.patch # https://github.com/KDAB/KDStateMachineEditor/pull/131
)

set(KDSME_CMAKE_OPTIONS)
if(VCPKG_TARGET_IS_WINDOWS)
    list(APPEND KDSME_CMAKE_OPTIONS
        "-DDOT_TOOL=${CURRENT_HOST_INSTALLED_DIR}/tools/graphviz/dot${VCPKG_HOST_EXECUTABLE_SUFFIX}"
    )
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DKDSME_DOCS=OFF
        -DKDSME_EXAMPLES=OFF
        -DBUILD_TESTING=OFF
        ${KDSME_CMAKE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(PACKAGE_NAME KDSME-qt6 CONFIG_PATH lib/cmake/KDSME-qt6)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/share/doc"
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE.txt"
        "${SOURCE_PATH}/LICENSES/BSD-3-Clause.txt"
        "${SOURCE_PATH}/LICENSES/GPL-3.0-or-later.txt"
        "${SOURCE_PATH}/LICENSES/LicenseRef-CISST.txt"
        "${SOURCE_PATH}/LICENSES/LicenseRef-Qt-Commercial.txt"
        "${SOURCE_PATH}/LICENSES/GPL-3.0-only.txt"
        "${SOURCE_PATH}/LICENSES/LGPL-2.1-only.txt"
        "${SOURCE_PATH}/LICENSES/LicenseRef-KDAB-KDStateMachineEditor.txt"
        "${SOURCE_PATH}/LICENSES/MIT.txt"
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
