vcpkg_download_distfile(ARCHIVE
    URLS "https://downloads.unidata.ucar.edu/netcdf-c/${VERSION}/netcdf-c-${VERSION}.tar.gz"
    FILENAME "netcdf-c-${VERSION}.tar.gz"
    SHA512 981561b36b54d331b55c4987b3300582e8bb9937eaebd465a1047fce4c9a1ad0fc6f37bfa7feb7da800900729b01e82aa3ad36aace5c68e55b97ccf55a491abe
)
# The 4.10.1 release tarball omits libncpoco/SourceLicence.
vcpkg_download_distfile(NCPOCO_LICENSE
    URLS "https://raw.githubusercontent.com/Unidata/netcdf-c/v${VERSION}/libncpoco/SourceLicence"
    FILENAME "netcdf-c-${VERSION}-libncpoco-SourceLicence"
    SHA512 436c14225110b4d448aec827c2db35b8e6a874b13deb6538ddb78350502dcd1e92d88db946f76b891bfb79e8fce4936534bdda1306d673a9afaf4e7db2567730
)
vcpkg_extract_source_archive(SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    PATCHES
        no-install-deps.patch
        dependencies.diff
        fix-pkgconfig.patch
        mremap.diff
        plugin-install-dir.diff
        fstat.patch
        android-pthread.patch # https://github.com/Unidata/netcdf-c/pull/3453
)
file(GLOB_RECURSE modules "${SOURCE_PATH}/cmake/modules/Find*.cmake")
set(vendored_bzip2 blocksort.c huffman.c crctable.c randtable.c compress.c decompress.c bzlib.c bzlib.h bzlib_private.h)
list(TRANSFORM vendored_bzip2 PREPEND "${SOURCE_PATH}/plugins/")
file(GLOB vendored_tinyxml2 "${SOURCE_PATH}/libncxml/tinyxml2.*")
file(REMOVE ${modules} ${vendored_bzip2} ${vendored_tinyxml2})

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        dap         NETCDF_ENABLE_DAP
        nczarr      NETCDF_ENABLE_NCZARR
        nczarr-zip  NETCDF_ENABLE_NCZARR_ZIP
        netcdf-4    NETCDF_ENABLE_HDF5
        plugins     NETCDF_ENABLE_PLUGINS
        plugins     NETCDF_ENABLE_FILTER_BZ2
        plugins     NETCDF_PLUGIN_INSTALL
        szip        NETCDF_ENABLE_FILTER_SZIP
        tools       NETCDF_BUILD_UTILITIES
        zstd        NETCDF_ENABLE_FILTER_ZSTD
)
if(NETCDF_ENABLE_DAP OR NETCDF_ENABLE_NCZARR)
    list(APPEND FEATURE_OPTIONS "-DVCPKG_LOCK_FIND_PACKAGE_CURL=ON")
else()
    list(APPEND FEATURE_OPTIONS "-DVCPKG_LOCK_FIND_PACKAGE_CURL=OFF")
endif()

if(VCPKG_TARGET_IS_UWP)
    string(APPEND VCPKG_C_FLAGS " /wd4996 /wd4703")
    string(APPEND VCPKG_CXX_FLAGS " /wd4996 /wd4703")
endif()
if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_MINGW)
    list(APPEND FEATURE_OPTIONS "-DHAVE_DIRENT_H=OFF")
endif()
vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    DISABLE_PARALLEL_CONFIGURE # netcdf-c configures in the source!
    OPTIONS
        -DBUILD_TESTING=OFF
        -DNETCDF_ENABLE_DAP_REMOTE_TESTS=OFF
        -DNETCDF_ENABLE_EXAMPLES=OFF
        -DNETCDF_ENABLE_FILTER_BLOSC=OFF
        -DNETCDF_ENABLE_FILTER_TESTING=OFF
        -DNETCDF_ENABLE_LIBXML2=OFF
        -DNETCDF_ENABLE_S3=OFF
        -DNETCDF_ENABLE_TESTS=OFF
        -DVCPKG_LOCK_FIND_PACKAGE_MakeDist=OFF
        -DVCPKG_LOCK_FIND_PACKAGE_PkgConfig=OFF
        -DVCPKG_LOCK_FIND_PACKAGE_ZLIB=ON
        ${FEATURE_OPTIONS}
    MAYBE_UNUSED_VARIABLES
        VCPKG_LOCK_FIND_PACKAGE_CURL
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH "lib/cmake/netCDF")
vcpkg_fixup_pkgconfig()

if(VCPKG_TARGET_IS_WINDOWS AND VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/netcdf.h" "defined(DLL_NETCDF)" "1")
endif()
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/bin/nc-config" "${CURRENT_PACKAGES_DIR}/bin/nc-config") # invalid
if("tools" IN_LIST FEATURES)
    vcpkg_copy_tools(TOOL_NAMES nccopy ncdump ncgen ncgen3 AUTO_CLEAN)
else()
    vcpkg_clean_executables_in_bin(FILE_NAMES none)
endif()
file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/debug/lib/libnetcdf.settings"
    "${CURRENT_PACKAGES_DIR}/lib/libnetcdf.settings"
)
set(ncpoco_copyright "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel/libncpoco COPYRIGHT")
file(COPY_FILE "${SOURCE_PATH}/libncpoco/COPYRIGHT" "${ncpoco_copyright}")
set(ncpoco_source_license "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel/libncpoco SourceLicence")
file(COPY_FILE "${NCPOCO_LICENSE}" "${ncpoco_source_license}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYRIGHT" "${ncpoco_copyright}" "${ncpoco_source_license}")
