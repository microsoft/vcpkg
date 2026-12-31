vcpkg_download_distfile(archive
    URLS "https://github.com/mbroemme/libmpq/releases/download/v${VERSION}/libmpq-${VERSION}.tar.gz"
    FILENAME "libmpq-${VERSION}.tar.gz"
    SHA512 d0092c2261ebd44988943716ca8938f74bf62124a74d9e9eb36df0821e420270ea81d7bffb35e39657616fc7066160b773eb6954cd0475376242bec92a958463
)
vcpkg_extract_source_archive(SOURCE_PATH ARCHIVE "${archive}")

if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_MINGW)
    vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS -DBUILD_TESTING=OFF)
    vcpkg_cmake_install()
else()
    # Keep the link probes and installed metadata in sync.
    vcpkg_replace_string("${SOURCE_PATH}/configure" "-lbz2" [[-lbz2${mpq_debug_suffix}]])
    if(VCPKG_TARGET_IS_MINGW)
        set(zlib_name z)
        if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
            set(zlib_name zs)
        endif()
        vcpkg_replace_string("${SOURCE_PATH}/configure" "-lz" "-l${zlib_name}\${mpq_debug_suffix}")
    endif()
    vcpkg_make_configure(
        SOURCE_PATH "${SOURCE_PATH}"
        DEFAULT_OPTIONS_EXCLUDE "^--(bindir|docdir|mandir|datarootdir)="
        OPTIONS_DEBUG "mpq_debug_suffix=d"
    )
    vcpkg_make_install(OPTIONS "bin_SCRIPTS=")
    vcpkg_fixup_pkgconfig()
endif()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/share/doc"
    "${CURRENT_PACKAGES_DIR}/share/man"
)
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING.LESSER" "${SOURCE_PATH}/COPYING")
