if(VCPKG_USE_HEAD_VERSION)
    vcpkg_from_github(
        OUT_SOURCE_PATH SOURCE_PATH
        REPO tomh500/NinaUI
        HEAD_REF nightly-builds
    )
else()
    vcpkg_download_distfile(archive
        URLS "https://github.com/tomh500/NinaUI/releases/download/v${VERSION}/NinaUI-${VERSION}-source.zip"
        FILENAME "NinaUI-${VERSION}-source.zip"
        SHA512 5159e65a8ec2c2c0037752d17385d22f93e8d590a8940e306f279a76b50da8d088ccf19d7179305c8b13a7d8214c9ee82aada1f0ecb8d709dce08449b34d5a93
    )
    vcpkg_extract_source_archive(SOURCE_PATH ARCHIVE "${archive}")
endif()

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS feature_options
    FEATURES
        modern NINA_BUILD_MODERN
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${feature_options}
        -DNINA_CXX_STANDARD=17
        -DNINA_API_ONLY=OFF
        -DNINA_BUILD_EXAMPLES=OFF
        -DNINA_BUILD_TESTS=OFF
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME NinaUI)

# Upstream also installs the standalone SDK documentation and demo sources.
file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/share/NinaUI/docs"
    "${CURRENT_PACKAGES_DIR}/share/NinaUI/examples"
    "${CURRENT_PACKAGES_DIR}/share/NinaUI/output"
    "${CURRENT_PACKAGES_DIR}/share/NinaUI/tests"
)
file(REMOVE
    "${CURRENT_PACKAGES_DIR}/share/NinaUI/CHANGELOG.rst"
    "${CURRENT_PACKAGES_DIR}/share/NinaUI/LICENSE"
    "${CURRENT_PACKAGES_DIR}/share/NinaUI/README.rst"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
