
vcpkg_download_distfile(ARCHIVE
    URLS
        "https://downloads.apache.org/arrow/apache-arrow-nanoarrow-${VERSION}/apache-arrow-nanoarrow-${VERSION}.tar.gz"
        "https://archive.apache.org/dist/arrow/apache-arrow-nanoarrow-${VERSION}/apache-arrow-nanoarrow-${VERSION}.tar.gz"
    FILENAME "apache-arrow-nanoarrow-${VERSION}.tar.gz"
    SHA512 f6a9cfa71958191e61de7ec845bffb75cbee235e03c07b953806dbaf36316e82bf05bb00a8e925f62ede92474d856a8c0cd33d1a2a32f25ad87d8a2d1240a40d
)

vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
)

file(REMOVE_RECURSE "${SOURCE_PATH}/thirdparty")

string(COMPARE EQUAL ${VCPKG_LIBRARY_LINKAGE} "dynamic" NANOARROW_INSTALL_SHARED)

if ("ipc" IN_LIST FEATURES)
    set(FEATURE_OPTIONS "-DNANOARROW_IPC=ON")
    set(FLATCCRT_OPTIONS "-DNANOARROW_FLATCC_ROOT_DIR=${CURRENT_INSTALLED_DIR}")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DNANOARROW_INSTALL_SHARED=${NANOARROW_INSTALL_SHARED}
        -DNANOARROW_DEBUG_EXTRA_WARNINGS=OFF
        ${FEATURE_OPTIONS}
        ${FLATCCRT_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(
    PACKAGE_NAME nanoarrow
    CONFIG_PATH lib/cmake/nanoarrow
    DO_NOT_DELETE_PARENT_CONFIG_PATH
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib/cmake" "${CURRENT_PACKAGES_DIR}/lib/cmake")

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
if("ipc" IN_LIST FEATURES)
    file(APPEND "${CURRENT_PACKAGES_DIR}/share/${PORT}/usage"
        "    target_link_libraries(main PRIVATE nanoarrow::nanoarrow_ipc)\n")
endif()

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE.txt"
    "${SOURCE_PATH}/NOTICE.txt"
)
