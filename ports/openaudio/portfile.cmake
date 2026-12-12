# vcpkg portfile template for OpenAudio.
#
# Submitting to microsoft/vcpkg: fork vcpkg, copy this directory to
# ports/openaudio/, fill in the REF/SHA512 of the release tarball, run
# `vcpkg install openaudio --dry-run` locally, then open a PR. Refresh the
# sha512 with `vcpkg install openaudio` after each release; bump version in
# vcpkg.json in lockstep with the CMake project() version.
vcpkg_download_distfile(ARCHIVE
    URLS "https://github.com/wangqiqi/OpenAudio/archive/refs/tags/v1.0.0.tar.gz"
    FILENAME "openaudio-1.0.0.tar.gz"
    SHA512 b8386ea2b868d8844b0ae47f63dcaf9b2808fe712efd764518da3de6a5ea7c270c38bbf16c9a2e9317b3bca71c8eab10d1251d32953c3c6910040be4ef2e297a
)
vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_OA_TESTS=OFF
        -DBUILD_OA_SAMPLES=OFF
        -DBUILD_OA_BENCH=OFF
        # Static triplets get a static C API; dynamic triplets still build
        # the shared one through BUILD_SHARED_LIBS.
        -DOPENAUDIO_CAPI_SHARED=OFF
        # Modules: the default list minus tests; audioio/highgui behind features.
        -DOPENAUDIO_BUILD_LIST=core,dsp,audiocodecs,features,analysis,capi
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME OpenAudio CONFIG_PATH lib/cmake/OpenAudio)
vcpkg_copy_pdbs()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
