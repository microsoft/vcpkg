set(dependency_linkage "${VCPKG_LIBRARY_LINKAGE}")
vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH source_path
    REPO 1kbgz/fsspec-rs
    REF "v${VERSION}"
    SHA512 6906ff7c148f9d524859bae85f65984092407e45372b9d9f29ea20e8cce96167a4ca81e0690f2401113fea349ae75919c9b8e9e477f391c6adf3f7516a18e989
)

# The release locks crates.io dependencies by SHA256. Fetch them through
# vcpkg so asset caches and download-only installs also cover Cargo inputs.
set(vendor_dir "${source_path}/rust/vendor")
file(STRINGS "${CMAKE_CURRENT_LIST_DIR}/crates.sha512" crates)
foreach(crate IN LISTS crates)
    string(REPLACE " " ";" fields "${crate}")
    list(GET fields 0 name)
    list(GET fields 1 version)
    list(GET fields 2 sha512)
    set(archive_name "${name}-${version}.crate")
    vcpkg_download_distfile(archive
        URLS "https://static.crates.io/crates/${name}/${archive_name}"
        FILENAME "${archive_name}"
        SHA512 "${sha512}"
    )
    file(ARCHIVE_EXTRACT INPUT "${archive}" DESTINATION "${vendor_dir}")
    file(SHA256 "${archive}" sha256)
    file(WRITE "${vendor_dir}/${name}-${version}/.cargo-checksum.json"
        "{\"files\":{},\"package\":\"${sha256}\"}\n")
    file(GLOB notices "${vendor_dir}/${name}-${version}/LICENSE*"
                      "${vendor_dir}/${name}-${version}/license*"
                      "${vendor_dir}/${name}-${version}/COPYING*"
                      "${vendor_dir}/${name}-${version}/NOTICE*"
                      "${vendor_dir}/${name}-${version}/UNLICENSE*")
    if(notices)
        file(INSTALL ${notices} DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}/licenses/${name}-${version}")
    endif()
endforeach()
# object_store uses CRC through Rust. The default ffi feature also exports
# crc_fast_* from libfsspec, alongside its public fsspec_* symbols.
vcpkg_replace_string("${vendor_dir}/object_store-0.14.2/Cargo.toml"
    "[dependencies.crc-fast]\n" "[dependencies.crc-fast]\ndefault-features = false\nfeatures = [\"std\", \"panic-handler\"]\n")
if(EXISTS "${CURRENT_INSTALLED_DIR}/include/git2-experimental/experimental.h")
    # libgit2[sha256] changes the ABI of git_oid and the installed library
    # and header names. Enable the corresponding layout in the Rust bindings.
    vcpkg_replace_string("${source_path}/rust/Cargo.toml" "\"vendored-libgit2\"" "\"unstable-sha256\"")
    vcpkg_replace_string("${vendor_dir}/libgit2-sys-0.18.8+1.9.7/build.rs"
        "git2/experimental.h" "git2-experimental/experimental.h")
endif()
file(MAKE_DIRECTORY "${source_path}/rust/.cargo")
file(WRITE "${source_path}/rust/.cargo/config.toml" [=[
[source.crates-io]
replace-with = "vcpkg"
[source.vcpkg]
directory = "vendor"
[net]
offline = true
]=])

include("${CMAKE_CURRENT_LIST_DIR}/rust-toolchain.cmake")
vcpkg_find_acquire_program(PKGCONFIG)
set(ENV{CARGO_HOME} "${CURRENT_BUILDTREES_DIR}/cargo-home")
set(ENV{PKG_CONFIG} "${PKGCONFIG}")
set(ENV{PKG_CONFIG_PATH} "")
set(ENV{LIBGIT2_NO_VENDOR} 1)
# aws-lc-sys otherwise probes the host for an installation of AWS-LC.
set(ENV{AWS_LC_SYS_USE_SYSTEM} 0)
if(dependency_linkage STREQUAL "static")
    set(ENV{PKG_CONFIG_ALL_STATIC} 1)
    set(zlib_kind static)
else()
    set(zlib_kind dylib)
endif()
if(VCPKG_OSX_DEPLOYMENT_TARGET)
    set(ENV{MACOSX_DEPLOYMENT_TARGET} "${VCPKG_OSX_DEPLOYMENT_TARGET}")
endif()
foreach(config IN ITEMS release debug)
    if(VCPKG_BUILD_TYPE AND NOT VCPKG_BUILD_TYPE STREQUAL config)
        continue()
    endif()
    if(config STREQUAL "release")
        set(profile --release)
        set(subdir "")
    else()
        set(profile "")
        set(subdir "/debug")
    endif()
    set(ENV{PKG_CONFIG_LIBDIR} "${CURRENT_INSTALLED_DIR}${subdir}/lib/pkgconfig:${CURRENT_INSTALLED_DIR}/share/pkgconfig")
    set(target_dir "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}")
    set(soname "")
    if(VCPKG_TARGET_IS_LINUX)
        set(soname -- -C link-arg=-Wl,-soname,libfsspec.so)
    endif()
    # Override libz-sys's build script: its compiler probe can otherwise fall
    # back to vendored zlib even after pkg-config found the installed port.
    set(zlib_override "target.${rust_host}.z")
    vcpkg_execute_required_process(
        COMMAND "${CARGO}"
                --config "${zlib_override}.rustc-link-lib=['${zlib_kind}=z']"
                --config "${zlib_override}.rustc-link-search=['native=${CURRENT_INSTALLED_DIR}${subdir}/lib']"
                --config "${zlib_override}.include='${CURRENT_INSTALLED_DIR}/include'"
                rustc --frozen --package fsspec_capi --lib --target-dir "${target_dir}" ${profile} ${soname}
        WORKING_DIRECTORY "${source_path}/rust"
        LOGNAME "build-${TARGET_TRIPLET}-${config}"
    )
    file(INSTALL "${target_dir}/${config}/libfsspec${VCPKG_TARGET_SHARED_LIBRARY_SUFFIX}"
         DESTINATION "${CURRENT_PACKAGES_DIR}${subdir}/lib")
endforeach()

file(INSTALL "${source_path}/rust/capi/include/fsspec.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include/fsspec")
file(INSTALL "${source_path}/rust/license-overrides.json" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}/licenses")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${source_path}/LICENSE")
