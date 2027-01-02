string(REGEX REPLACE "[.]([0-9])\$" ".0\\1" upstream_version "${VERSION}")

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO ip7z/7zip
    REF "${upstream_version}"
    SHA512 e273f6aca0f262ab5a992714ee941eb82130f2f9be157c411b1e0b700b9b9a84c19cd133710f390fe470d293bc599ec94cbda77ad053222e6c8e9c8b447f07af
    HEAD_REF main
    PATCHES
        sort-asm.diff
        fix_timespec_get_broken_on_android.patch
)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/7zip-config.cmake.in" DESTINATION "${SOURCE_PATH}")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DVCPKG_TARGET_ARCHITECTURE=${VCPKG_TARGET_ARCHITECTURE}"
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()

vcpkg_cmake_config_fixup()

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/DOC/License.txt"
        "${SOURCE_PATH}/DOC/copying.txt"
        "${SOURCE_PATH}/DOC/unRarLicense.txt"
    COMMENT "LicenseRef-unRAR is the upstream unRAR restriction bundled with 7-Zip; its distribution terms differ from SPDX's UnRAR. The public-domain notices are in upstream source headers such as C/Md5.c and C/Sha3.c."
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
