vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_download_distfile(ARCHIVE
    URLS "https://github.com/wangqiqi/OpenAudio/archive/refs/tags/v1.8.1.tar.gz"
    FILENAME "openaudio-1.8.1.tar.gz"
    SHA512 584b96e62a07f4cf3362bf2dc8e9ac96fe8538673203b4b9b71ba4052891fddf1c3bca9866abb3624037f3d3afc92875186e53585abcf01250682dbed9c27bf6
)
vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
)

set(OPENAUDIO_BUILD_LIST "core,dsp,audiocodecs,features,analysis,capi")
if("audioio" IN_LIST VCPKG_MANIFEST_FEATURES)
    string(APPEND OPENAUDIO_BUILD_LIST ",audioio")
endif()
if("highgui" IN_LIST VCPKG_MANIFEST_FEATURES)
    string(APPEND OPENAUDIO_BUILD_LIST ",audioio,highgui")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_OA_TESTS=OFF
        -DBUILD_OA_SAMPLES=OFF
        -DBUILD_OA_BENCH=OFF
        -DOPENAUDIO_CAPI_SHARED=OFF
        "-DOPENAUDIO_BUILD_LIST=${OPENAUDIO_BUILD_LIST}"
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME OpenAudio CONFIG_PATH lib/cmake/OpenAudio)
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
