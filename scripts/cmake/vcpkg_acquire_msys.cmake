# Full mirror list: https://github.com/msys2/MSYS2-packages/blob/master/pacman-mirrors/mirrorlist.msys
set(Z_VCPKG_ACQUIRE_MSYS_MIRRORS
    # Alternative primary
    "https://repo.msys2.org/"
    # Tier 1
    "https://mirror.yandex.ru/mirrors/msys2/"
    "https://mirrors.tuna.tsinghua.edu.cn/msys2/"
    "https://mirrors.ustc.edu.cn/msys2/"
    "https://mirror.selfnet.de/msys2/"
)

# Downloads the given package
function(z_vcpkg_acquire_msys_download_package out_archive)
    cmake_parse_arguments(PARSE_ARGV 1 "arg" "" "URL;SHA512;FILENAME" "")
    if(DEFINED arg_UNPARSED_ARGUMENTS)
        message(FATAL_ERROR "internal error: z_vcpkg_acquire_msys_download_package passed extra args: ${arg_UNPARSED_ARGUMENTS}")
    endif()

    string(REPLACE "https://repo.msys2.org/" "https://mirror.msys2.org/" all_urls "${arg_URL}")
    foreach(mirror IN LISTS Z_VCPKG_ACQUIRE_MSYS_MIRRORS)
        string(REPLACE "https://mirror.msys2.org/" "${mirror}" mirror_url "${arg_URL}")
        list(APPEND all_urls "${mirror_url}")
    endforeach()

    z_vcpkg_download_distfile(msys_archive
        URLS ${all_urls}
        SHA512 "${arg_SHA512}"
        FILENAME "${arg_FILENAME}"
    )
    set("${out_archive}" "${msys_archive}" PARENT_SCOPE)
endfunction()

# Declares a package
# Writes to the following cache variables:
#   - Z_VCPKG_MSYS_PACKAGES_AVAILABLE
#   - Z_VCPKG_MSYS_${arg_NAME}_URL
#   - Z_VCPKG_MSYS_${arg_NAME}_SHA512
#   - Z_VCPKG_MSYS_${arg_NAME}_FILENAME
#   - Z_VCPKG_MSYS_${arg_NAME}_DEPS
#   - Z_VCPKG_MSYS_${arg_NAME}_PATCHES
#   - Z_VCPKG_MSYS_${arg_NAME}_DIRECT
#   - Z_VCPKG_MSYS_${arg_NAME}_PROVIDES
#   - Z_VCPKG_MSYS_${alias}_PROVIDED_BY
function(z_vcpkg_acquire_msys_declare_package)
    cmake_parse_arguments(PARSE_ARGV 0 arg "DIRECT" "NAME;URL;SHA512" "DEPS;PATCHES;PROVIDES")

    if(DEFINED arg_UNPARSED_ARGUMENTS)
        message(FATAL_ERROR "internal error: z_vcpkg_acquire_msys_declare_package passed extra args: ${arg_UNPARSED_ARGUMENTS}")
    endif()
    foreach(required_arg IN ITEMS URL SHA512)
        if(NOT DEFINED arg_${required_arg})
            message(FATAL_ERROR "internal error: z_vcpkg_acquire_msys_declare_package requires argument: ${required_arg}")
        endif()
    endforeach()

    if(arg_DIRECT)
        if(NOT arg_NAME)
            message(FATAL_ERROR "internal error: z_vcpkg_acquire_msys_declare_package requires argument: NAME")
        endif()
        get_filename_component(filename "${arg_URL}" NAME)
    else()
        if(NOT arg_URL MATCHES [[^https://mirror\.msys2\.org/.*/(([^/]*)-[^-/]+-[^-/]+-[^-/]+\.pkg\.tar\.(xz|zst))$]])
            message(FATAL_ERROR "internal error: regex does not match supplied URL to vcpkg_acquire_msys: ${arg_URL}")
        endif()
        set(filename "msys2-${CMAKE_MATCH_1}")
        if(NOT DEFINED arg_NAME)
            set(arg_NAME "${CMAKE_MATCH_2}")
        endif()
        if(Z_VCPKG_MSYS_${arg_NAME}_DIRECT)
            return()
        endif()
        if(arg_NAME IN_LIST Z_VCPKG_MSYS_PACKAGES_AVAILABLE)
            message(FATAL_ERROR "Redeclaration of package '${arg_NAME}'")
        endif()
    endif()

    list(APPEND Z_VCPKG_MSYS_PACKAGES_AVAILABLE "${arg_NAME}")
    set(Z_VCPKG_MSYS_PACKAGES_AVAILABLE "${Z_VCPKG_MSYS_PACKAGES_AVAILABLE}" CACHE INTERNAL "")
    set(Z_VCPKG_MSYS_${arg_NAME}_URL "${arg_URL}" CACHE INTERNAL "")
    set(Z_VCPKG_MSYS_${arg_NAME}_SHA512 "${arg_SHA512}" CACHE INTERNAL "")
    set(Z_VCPKG_MSYS_${arg_NAME}_FILENAME "${filename}" CACHE INTERNAL "")
    set(Z_VCPKG_MSYS_${arg_NAME}_DEPS "${arg_DEPS}" CACHE INTERNAL "")
    set(Z_VCPKG_MSYS_${arg_NAME}_PATCHES "${arg_PATCHES}" CACHE INTERNAL "")
    set(Z_VCPKG_MSYS_${arg_NAME}_DIRECT "${arg_DIRECT}" CACHE INTERNAL "")
    set(Z_VCPKG_MSYS_${arg_NAME}_PROVIDES "${arg_PROVIDES}" CACHE INTERNAL "")
    foreach(name IN LISTS arg_PROVIDES)
        set(Z_VCPKG_MSYS_${name}_PROVIDED_BY "${arg_NAME}" CACHE INTERNAL "")
    endforeach()
endfunction()

# Collects all required packages to satisfy the given input set
# Writes to the following cache variables:
#   - Z_VCPKG_MSYS_<name>_ARCHIVE
function(z_vcpkg_acquire_msys_download_packages)
    cmake_parse_arguments(PARSE_ARGV 0 "arg" "" "OUT_UNKNOWN;OUT_RESOLVED" "PACKAGES")
    set(backlog "${arg_PACKAGES}")
    list(REMOVE_DUPLICATES backlog)

    list(FILTER arg_PACKAGES EXCLUDE REGEX "^(mingw64|ucrt64|mingw-w64-)")
    if(NOT arg_PACKAGES STREQUAL "" AND NOT "msys2-runtime" IN_LIST arg_PACKAGES)
        list(APPEND backlog "msys2-runtime")
    endif()

    set(unknown "")
    set(resolved "")
    set(need_msys_runtime 0)
    while(NOT backlog STREQUAL "")
        list(POP_FRONT backlog name)
        if(DEFINED Z_VCPKG_MSYS_${name}_PROVIDED_BY AND NOT name IN_LIST Z_VCPKG_MSYS_PACKAGES_AVAILABLE)
            set(name "${Z_VCPKG_MSYS_${name}_PROVIDED_BY}")
            if(name IN_LIST resolved)
                continue()
            endif()
        endif()
        if(NOT name IN_LIST Z_VCPKG_MSYS_PACKAGES_AVAILABLE)
            list(APPEND unknown "${name}")
            continue()
        endif()
        list(APPEND resolved "${name}")
        list(REMOVE_ITEM Z_VCPKG_MSYS_${name}_DEPS ${resolved} ${backlog})
        list(APPEND backlog ${Z_VCPKG_MSYS_${name}_DEPS})

        z_vcpkg_acquire_msys_download_package(archive
            URL "${Z_VCPKG_MSYS_${name}_URL}"
            SHA512 "${Z_VCPKG_MSYS_${name}_SHA512}"
            FILENAME "${Z_VCPKG_MSYS_${name}_FILENAME}"
        )
        set(Z_VCPKG_MSYS_${name}_ARCHIVE "${archive}" CACHE INTERNAL "")
    endwhile()
    if(DEFINED arg_OUT_UNKNOWN)
        set("${arg_OUT_UNKNOWN}" "${unknown}" PARENT_SCOPE)
    endif()
    if(DEFINED arg_OUT_RESOLVED)
        set("${arg_OUT_RESOLVED}" "${resolved}" PARENT_SCOPE)
    endif()
endfunction()

# Returns a stable collection of hashes, regardless of package order
function(z_vcpkg_acquire_msys_collect_hashes out_hash)
    cmake_parse_arguments(PARSE_ARGV 1 "arg" "" "" "PACKAGES")
    list(SORT arg_PACKAGES)
    set(result "")
    foreach(name IN LISTS arg_PACKAGES)
        if(NOT DEFINED Z_VCPKG_MSYS_${name}_SHA512)
            message(FATAL_ERROR "SHA512 unknown for '${name}'.")
        endif()
        string(APPEND result "${Z_VCPKG_MSYS_${name}_SHA512}")
        foreach(patch IN LISTS Z_VCPKG_MSYS_${name}_PATCHES)
            file(SHA512 "${patch}" patch_sha)
            string(APPEND result "${patch_sha}")
        endforeach()
    endforeach()
    set(${out_hash} "${result}" PARENT_SCOPE)
endfunction()

function(vcpkg_acquire_msys out_msys_root)
    cmake_parse_arguments(PARSE_ARGV 1 "arg"
        "NO_DEFAULT_PACKAGES;Z_ALL_PACKAGES"
        "Z_DECLARE_EXTRA_PACKAGES_COMMAND"
        "PACKAGES;DIRECT_PACKAGES"
    )

    if(DEFINED arg_UNPARSED_ARGUMENTS)
        message(WARNING "vcpkg_acquire_msys was passed extra arguments: ${arg_UNPARSED_ARGUMENTS}")
    endif()

    z_vcpkg_acquire_msys_declare_all_packages()
    if(NOT "${arg_Z_DECLARE_EXTRA_PACKAGES_COMMAND}" STREQUAL "")
        cmake_language(CALL "${arg_Z_DECLARE_EXTRA_PACKAGES_COMMAND}")
    endif()
    set(requested "${arg_PACKAGES}")
    if(arg_Z_ALL_PACKAGES)
        set(requested "${Z_VCPKG_MSYS_PACKAGES_AVAILABLE}")
    elseif(NOT arg_NO_DEFAULT_PACKAGES)
        list(APPEND requested bash coreutils file gawk grep gzip diffutils make pkgconf sed)
    endif()

    if(DEFINED arg_DIRECT_PACKAGES AND NOT arg_DIRECT_PACKAGES STREQUAL "")
        list(LENGTH arg_DIRECT_PACKAGES direct_packages_length)
        math(EXPR direct_packages_parity "${direct_packages_length} % 2")
        math(EXPR direct_packages_number "${direct_packages_length} / 2")
        math(EXPR direct_packages_last "${direct_packages_number} - 1")

        if(direct_packages_parity EQUAL 1)
            message(FATAL_ERROR "vcpkg_acquire_msys(... DIRECT_PACKAGES ...) requires exactly pairs of URL/SHA512")
        endif()

        set(direct_packages "")
        # direct_packages_last > direct_packages_number - 1 > 0 - 1 >= 0, so this is fine
        foreach(index RANGE "${direct_packages_last}")
            math(EXPR url_index "${index} * 2")
            math(EXPR sha512_index "${url_index} + 1")
            list(GET arg_DIRECT_PACKAGES "${url_index}" url)
            list(GET arg_DIRECT_PACKAGES "${sha512_index}" sha512)
            get_filename_component(filename "${url}" NAME)
            if(NOT filename MATCHES "^(.*)-[^-]+-[^-]+-[^-]+\.pkg\.tar\..*$")
                message(FATAL_ERROR "Cannot determine package name for '${filename}'")
            endif()
            set(pkg_name "${CMAKE_MATCH_1}")
            z_vcpkg_acquire_msys_declare_package(
                NAME "${pkg_name}"
                URL "${url}"
                SHA512 "${sha512}"
                DIRECT
            )
            list(APPEND direct_packages "${pkg_name}")
        endforeach()
        list(INSERT requested 0 ${direct_packages})
    endif()

    z_vcpkg_acquire_msys_download_packages(
        PACKAGES ${requested}
        OUT_RESOLVED resolved
        OUT_UNKNOWN unknown
    )
    if(NOT unknown STREQUAL "")
        message(FATAL_ERROR "Unknown packages were required for vcpkg_acquire_msys(${requested}): ${unknown}
This can be resolved by explicitly passing URL/SHA pairs to DIRECT_PACKAGES.")
    endif()
    set(Z_VCPKG_MSYS_PACKAGES_RESOLVED "${resolved}" CACHE INTERNAL "Export for CI")

    z_vcpkg_acquire_msys_collect_hashes(hashes PACKAGES ${resolved})
    string(SHA512 total_hash "${hashes}")
    string(SUBSTRING "${total_hash}" 0 16 total_hash)
    set(path_to_root "${DOWNLOADS}/tools/msys2/${total_hash}")

    if(NOT EXISTS "${path_to_root}")
        file(REMOVE_RECURSE "${path_to_root}.tmp")
        file(MAKE_DIRECTORY "${path_to_root}.tmp/tmp")
        foreach(name IN LISTS resolved)
            file(ARCHIVE_EXTRACT
                INPUT "${Z_VCPKG_MSYS_${name}_ARCHIVE}"
                DESTINATION "${path_to_root}.tmp"
            )
            if(Z_VCPKG_MSYS_${name}_PATCHES)
                z_vcpkg_apply_patches(
                    SOURCE_PATH "${path_to_root}.tmp"
                    PATCHES ${Z_VCPKG_MSYS_${name}_PATCHES}
                )
            endif()
        endforeach()
        file(RENAME "${path_to_root}.tmp" "${path_to_root}")
    endif()
    # Due to skipping the regular MSYS2 installer,
    # some config files need to be established explicitly.
    if(NOT EXISTS "${path_to_root}/etc/fstab")
        # This fstab entry removes the cygdrive prefix from paths.
        file(WRITE "${path_to_root}/etc/fstab" "none  /  cygdrive  binary,posix=0,noacl,user  0  0")
    endif()
    # No pkgconfig hints from msys2 installation
    file(REMOVE_RECURSE
        "${path_to_root}/clangarm64/lib/pkgconfig"
        "${path_to_root}/clang64/lib/pkgconfig"
        "${path_to_root}/mingw64/lib/pkgconfig"
        "${path_to_root}/ucrt64/lib/pkgconfig"
        "${path_to_root}/usr/lib/pkgconfig"
    )
    message(STATUS "Using msys root at ${path_to_root}")
    set("${out_msys_root}" "${path_to_root}" PARENT_SCOPE)
endfunction()

macro(z_vcpkg_acquire_msys_declare_all_packages)
    set(Z_VCPKG_MSYS_PACKAGES_AVAILABLE "" CACHE INTERNAL "")

    # The following list can be updated via test port vcpkg-ci-msys2[update-all].
    # Upstream binary package information is available via
    # https://packages.msys2.org/search?t=binpkg&q=<Pkg>

    # msys subsystem
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/autoconf-wrapper-20260320-1-any.pkg.tar.zst"
        SHA512 87f793f5c7d01cf2719b75cf898db9a46ceccb7d3c4c19944abf6f6ce30e91898c274434e97d0f3d06a5edf989a792c87fadb04e40175217de9f0c9e3d21ed13
        PROVIDES autoconf
        DEPS bash sed autoconf2.73 autoconf2.72
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/autoconf2.72-2.72-4-any.pkg.tar.zst"
        SHA512 d164e3089d0a8836e5fee2d8f9d625eb42e1730db2a3b0155bc412b89301f6246609c5e4343d5d14df33d446a934ccf48777f35c3a6cb02de63b60223eacdf9e
        DEPS awk bash diffutils m4 perl sed
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/autoconf-archive-2024.10.16-1-any.pkg.tar.zst"
        SHA512 bb7a1a14d5e291da646c00e0bcc6663500c9c0ac00079a88d06956fa2e37749c3c2431cba647e41ce3840f323b73198ea0cf54e07014ac2345de47e7069d0581
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/automake-wrapper-20261107-1-any.pkg.tar.zst"
        SHA512 f325fac33ba65bdbb9f25ea3b895693a769c27e4a9d573460e8ee7a3546eda9ef76186c9d43597148dc7e0bef34448ba454071d2551cfc94bb2bf77b8246d283
        PROVIDES automake
        DEPS automake1.17 automake1.18 automake1.19 automake1.20 bash gawk
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/automake1.17-1.17-2-any.pkg.tar.zst"
        SHA512 7229bc8f0ffb1aa9a4323c91d86ade5affab46571c2ec42b89f9d251467be027f2daccf4a327a7a15346dc793f135894e1482c8cea4b4e4f0315bfcb5086b08e
        DEPS bash perl
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/automake1.18-1.18.1-2-any.pkg.tar.zst"
        SHA512 818b7676b011921736e1faffeaadc2b5e01384f44acd8701cfa591705c2fe12ff91df546547fb5eae02fba50a2984e27f047d41dc0d8b99c1e132966bbe42b73
        DEPS bash perl
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/automake1.19-1.19-1-any.pkg.tar.zst"
        SHA512 a96c9ae90e3dad94964a3254ef8538f8a690d046a48ea44a8c08f8c267334e2f6d98903ac95a0505e35420cdf7128a285d2a4cda8c0e43c971464d02096ef566
        DEPS bash perl
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/automake1.20-1.20-1-any.pkg.tar.zst"
        SHA512 c1a9a1fa19f3116d0eb1906c9e4165dc15927e38b1f7845dba363888dccae64b5e23a7770af5d35386d83b130b3dbb5f1d940faf80ebd720865b5358cf62b09e
        DEPS bash perl
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/bash-5.3.020-1-x86_64.pkg.tar.zst"
        SHA512 a0b1244c542d3afe0c15fba79eb41c9a606d5d60f8796320be8e2e31006ea860d13ffa46620de6d0b496fd7cdeef6d566f55341fdf84283148a8a85aa1e99552
        PROVIDES sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/binutils-2.47-1-x86_64.pkg.tar.zst"
        SHA512 a7b09b8835199b521dd8a09641d94eb0171fe393062ff8c97c63fd14b7ef492089586264a4b6c3d364039b5645e3a7799828e7c72e4a493f791511d8e67a91b0
        DEPS libiconv libintl zlib zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/bzip2-1.0.8-4-x86_64.pkg.tar.zst"
        SHA512 1d2ce42c6775c0cb0fe9c2863c975fd076579131d0a5bce907355315f357df4ee66869c9c58325f5b698f3aba2413b2823deda86dd27fdb6e2e5e5d4de045259
        DEPS libbz2
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/coreutils-8.32-5-x86_64.pkg.tar.zst"
        SHA512 63f99348e654440458f26e9f52ae3289759a5a03428cf2fcf5ac7b47fdf7bf7f51d08e3346f074a21102bee6fa0aeaf88b8ebeba1e1f02a45c8f98f69c8db59c
        DEPS libiconv libintl gmp
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/diffutils-3.12-1-x86_64.pkg.tar.zst"
        SHA512 9b486fa45e827392eda39cff268530b0f3bdc5cc80881b55ae610828f861e6a63b790f395976277085b469423264ade705e5a0ecdf7b22fc8c017fc3d90acc78
        DEPS libiconv libintl sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/file-5.48-1-x86_64.pkg.tar.zst"
        SHA512 a44e90c23b768c10cf7efa4f4610a630508b1eba2f21e1f1e35082e751e5a710974cee278c3930a739411c8f3c50e8b8416be1f19531c0e4166ade63426fbb7d
        DEPS gcc-libs libbz2 liblzma libzstd zlib
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/findutils-4.11.0-2-x86_64.pkg.tar.zst"
        SHA512 612f5c5780d819f7e1ba414d660063e96ee5aa31bd9ccbcbfb3896a5e062df0ff4b9a741cc14e381e5b1047a3d993c776aa645e2abad898a9b02d95a2424baf4
        DEPS libintl libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/gawk-5.4.1-1-x86_64.pkg.tar.zst"
        SHA512 35ed345ec890fac920929bca26eade4edf1f409ae302371a24bbbf746712b62f16e05cfcf816ec13a42bfe2c2b75c46b922c0353b9665f5293dec65f13ed30bf
        PROVIDES awk
        DEPS libintl libreadline mpfr sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/gcc-libs-15.3.0-1-x86_64.pkg.tar.zst"
        SHA512 49bfaaf4fb7417d29ca9e32bad19dfa85a303c82a948243c07fa6553c53b75a9504bb046468cafa156c701bfd76e9252b0861dead94afd1163bd55cbe52286bf
    )
    # This package shouldn't be a here
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/gettext-devel-0.22.5-2-x86_64.pkg.tar.zst"
        SHA512 a83e147f29fe6f4a73efce7ef13674a012b00180d9b214bfaddf6ba4b4a28328a464aa59090867b999b724254faae151ea20bdccf4626517e8caffc1ce9f3255
        DEPS gettext-tools # libiconv-devel
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/gettext-runtime-0.22.5-2-x86_64.pkg.tar.zst"
        SHA512 8d6d35a12d714b51a7e91e419d844ba989447a6079c55ae6604c6152c78b768f058ee139e8332e52128eb61602f9bf2a22f83ad1b0de06c640d04b5f0bfaf5de
        DEPS libiconv libintl
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/gettext-tools-0.22.5-2-x86_64.pkg.tar.zst"
        SHA512 5a06824025407373d75a816e51efff26160e87870c22eeb0948abe768d5b48f02b64031595d98d6a21c72e0631de4be093197d2a0efd1effda1dc804f40ab153
        PROVIDES gettext libasprintf libgettextpo
        DEPS gcc-libs gettext-runtime libiconv libintl
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/gmp-6.3.0-2-x86_64.pkg.tar.zst"
        SHA512 739ef6b80f98cac58020d559f407fdabf0f70a1fd8ced4d2473d67427a263ea87ded3efd6c38c221e0a80c7791991c940d7823364eee594ad40cd03694a6d36e
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/grep-1~3.12-1-x86_64.pkg.tar.zst"
        SHA512 035619dfbd35c8b9163a6d51cb0b868ceed2fdc85d1e966532cbf4d6398a34b987f2266a4569bb44fd8a0ed09a894c6c8e07d1ddc8e2f35626bdbf30f774f47d
        DEPS libiconv libintl libpcre2_8 sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/gzip-1.15-1-x86_64.pkg.tar.zst"
        SHA512 91a0139714d9a54e52263911073d27b6e614b314d21b0885bc6c49f402371ddec48fa352b2caec8ce3f7a889deabbb325cd057f8b9355a47f949775092cb1505
        DEPS bash
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libbz2-1.0.8-4-x86_64.pkg.tar.zst"
        SHA512 5a7be6d04e55e6fb1dc0770a8c020ca24a317807c8c8a4813146cd5d559c12a6c61040797b062e441645bc2257b390e12dd6df42519e56278a1fe849fe76a1c4
        DEPS gcc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libiconv-1.19-1-x86_64.pkg.tar.zst"
        SHA512 326c3edaff3c1b8982cd5bec7c07fffd0da776271ed16b0ff0ea66c004d937194376f6804ecf35901df4e766879c774a624294d2b383dcea5f53f20257452170
        DEPS gcc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libintl-0.22.5-2-x86_64.pkg.tar.zst"
        SHA512 4c34cc78d9418e26cd8b65d00e35cc015972ceafcc365d819ea71eaeee619f8c392ab965d7071e9b6045a0d68b5c22b2647d95581502314a041932b6234ca7ef
        DEPS gcc-libs libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/liblzma-5.8.4-1-x86_64.pkg.tar.zst"
        SHA512 e4d72b3313e41aa386d7a7bfe92878a7f676ff2a2fea2d034493dd997de8c0aeeb44e952cd0544e5118d1cca4752a65aed6f0833470062fa88341c4b0bb83751
        # This package installs only a DLL. No extra deps.
        DEPS # gettext libiconv sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libpcre2_8-10.50-1-x86_64.pkg.tar.zst"
        SHA512 5a67bf4d09143eade5500873d63be4c9fc6f6f40ab79171426616289ed0f654b3a39b0a1656b7b57cbeae709cc482b1a79f87ce2478123cbc2f21eb3d8a52c2c
        DEPS gcc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libreadline-8.3.006-1-x86_64.pkg.tar.zst"
        SHA512 87b322531d4e6ba14ffbf956bde79db5a8153fa103ef212ea3008d1813c7ad583c22547ed8984c184e8698215ccb1557d4cf1c24ea26ae45363556570b91bf36
        DEPS ncurses
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libtool-2.6.2-1-x86_64.pkg.tar.zst"
        SHA512 1d8f0fe447f5ac9cbef8c46097258cdc2d5b9052bbac23aa608f3d5378a55ac91575d3ea2efdc7f2b0cb3ce44b3500d44ffa59dd0d22476a5338aae919634007
        DEPS bash
             # extra deps which are really needed
             awk findutils grep sed tar
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libxcrypt-4.5.2-1-x86_64.pkg.tar.zst"
        SHA512 98b775bc22fe120846b60353483f3ce8f9aacb33941392a49c96720e0217a76ee44cf867dcd61055d65933e0eae157af6d99bcd2221ab512de876030d76ccb9a
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libzstd-1.5.7-1-x86_64.pkg.tar.zst"
        SHA512 02cf577567773f7f93f4df404d3b0a62d0cab4b2b63c76d572ef3af591e9fe6571b3d7e79e868ae5d7967b8f540941489a4004367c64113e1688f392827fc6cd
        DEPS gcc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/m4-1.4.21-1-x86_64.pkg.tar.zst"
        SHA512 fcb1254c5df1b4760ca5af3ad109f06b659a51e43eef6a498c2af70dc3ce5150d8f1938cad47fa7be0eac97e447ac5a38ac63ee16383fce445dcf7cc766ad76f
        DEPS bash gcc-libs libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/make-4.4.1-3-x86_64.pkg.tar.zst"
        SHA512 52c08ceb977109570a97fe32a934a4bd27d471de4d7c53259cbdf9902706261bb771ebad9978d122f3498d1634d170da7ef378fd33592a4fec489a8710198677
        DEPS libintl sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/mpfr-4.2.2-1-x86_64.pkg.tar.zst"
        SHA512 80fa09c637c4ff3943b20a5b74e945c7084e1f7d571d7124a5b45926533a24125a0027167f99eb9c1e9f96fc3d61344e23c0b4471815846d90367bcfb8f89eba
        DEPS gmp
    )
    if(X_VCPKG_USE_MSYS2_RUNTIME_3.4) # temporary option, for Windows 7.0 and 8.0, or in case of regressions
        z_vcpkg_acquire_msys_declare_package(
            URL "https://mirror.msys2.org/msys/x86_64/msys2-runtime-3.4-3.4.10-5-x86_64.pkg.tar.zst"
            SHA512 069fa1be3c7dafc2eb2d6a53af2782ef96eca2456a1e26024f52ec6ce21306bd4640d2caa301e8c6898a7ea85781ed67505c1f17cffc4e2f5114114047e4c10f
            PROVIDES msys2-runtime
        )
    else()
        z_vcpkg_acquire_msys_declare_package(
            URL "https://mirror.msys2.org/msys/x86_64/msys2-runtime-3.6.10-4-x86_64.pkg.tar.zst"
            SHA512 b0380c668456dbbcbee5695181be446357b9e1765a51cdf7140f247ccb06c37e064c79b17a0d50f3faa21eb13d08f228608ceb729a87c0862742e8b6161bc281
        )
    endif()
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/ncurses-6.6-2-x86_64.pkg.tar.zst"
        SHA512 a595a665ee7eedcced553902e48b5ed3240da60a7ca0a856dbe84cfba8bb1739629a55f1645ff9a44b77569646883ef125e2ed3c730b815e4b89e2df53dd6017
        DEPS gcc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/patch-2.8-2-x86_64.pkg.tar.zst"
        SHA512 876510f8f28b883deea6c81d0ab8e83b13972ee4d8e0f2799f9b64c2f7c3c753ba74db198a60c792601d720887b40273eca602025437fe43e76e4442abd9a1c9
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/perl-5.42.3-2-x86_64.pkg.tar.zst"
        SHA512 bcd6f682bf38f06ff291de6f8e03ea0e9fdb37bcee7ddf7ffbe273ad58d2e9eadb47a8b3a9c1be761f5f8a9b5d59369b5a2fd07037c5e408e646809bd9950886
        DEPS coreutils libxcrypt sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/pkgconf-3.0.7-1-x86_64.pkg.tar.zst"
        SHA512 8911e56f1a6acd34dd8e775f4a5d64cf09e05aa659d267acb79de3760157e5e64d2aecd61762da37e661142c348dce3d8cbad14a50ac958186abfcf74692b94c
        PROVIDES pkg-config
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/sed-4.9-1-x86_64.pkg.tar.zst"
        SHA512 8006a83f0cc6417e3f23ffd15d0cbca2cd332f2d2690232a872ae59795ac63e8919eb361111b78f6f2675c843758cc4782d816ca472fe841f7be8a42c36e8237
        DEPS libintl sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/tar-1.35-3-x86_64.pkg.tar.zst"
        SHA512 73ad6a144c259368f4307b9570b8dd6faf57b2c3fc5af32e311621edc757efa33d99abdb26aecad682f91eee11414c9e5b9b104bb028a58a952b1f736b4cbc2e
        DEPS libiconv libintl sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/texinfo-7.2-3-x86_64.pkg.tar.zst"
        SHA512 8dc457aa5d5438093d2e5f8cb91e6da65ff7bc9234799eefbe46c68b9833e2089dfddbf222eba1aa87ac600df5fa12bb5d3ed4b7608e08788d46a57ed4effb1d
        DEPS perl sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/unzip-6.0-3-x86_64.pkg.tar.zst"
        SHA512 1d6df49e826617ef3d3976be33361e189d8a5aee3a33ae79474fd08ca44ebd113981e6ba25c968b3cf5fb9826edd42dee21a97261cbc86fd8b143c950ba1f357
        DEPS bash libbz2
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/which-2.25-1-x86_64.pkg.tar.zst"
        SHA512 f1a125152af4c377d638cc941434e8a7a519d24745aad28e7039f2ea93772e03540caea91d4ce832923d4927db5568ac8fd71911e7d71932b3edc3b315d8f53f
        DEPS sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/xz-5.8.4-1-x86_64.pkg.tar.zst"
        SHA512 e67dbe8273c4e36ac3087b9d534ca7e1a35157ac7c213f63baed99990df04b129200d71f054e346a0bab22da72c3d9004da7d27c7e29f96c4328ed988c63dbe7
        DEPS libiconv libintl liblzma
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/zlib-1.3.2-1-x86_64.pkg.tar.zst"
        SHA512 248de8c6181252afcdec15ca2ddc0079c5a71f9e153a10eae0e613e8c252ad6c7bd4f326c50dc94ba1d0725e2f93a00548ade86e0daf7156758332c555ad34a2
        DEPS gcc-libs
    )

    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/autoconf2.73-2.73-1-any.pkg.tar.zst"
        SHA512 e8253f3a03f4c06a74cc04cc965a985ffa5c26d804c499dbeb5ba7182855b0f75206173f3dc886dbdba3e8b3704aee72aa9b0c501da11000f824e4f786134151
        DEPS awk m4 diffutils bash perl sed
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/zstd-1.5.7-1-x86_64.pkg.tar.zst"
        SHA512 2f8e0bec670853c149c7123522420c32560731f882e7b15df36d9dca7a43ca2003d9ab1bea588429770a895a832ea61165dbdf410ceb4fac4165a9c427179a9b
        DEPS gcc-libs libzstd
    )

    # ucrt64 subsystem
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-bzip2-1.0.8-4-any.pkg.tar.zst"
        SHA512 5d5687a72614506bd9bd1639b901a1ba73d9308b2b38c95f357d79562599861f321d382eaa896a2759a4e7cb51217a35b5fcd144de5d396b4d0c44f7d55cb054
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-ca-certificates-20261123-2-any.pkg.tar.zst"
        SHA512 1765b629a8dfae964c67934e25ff9129fc7c20fdc2510b35cbf68fd09a01a5aac09bf53089be5355daa36ebd04055d3802152b618de5c0ca9c524c5952901e13
        DEPS mingw-w64-ucrt-x86_64-p11-kit
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-expat-2.11.0-1-any.pkg.tar.zst"
        SHA512 5baf0decfed2c8726342bfb6dedf294b58845bfd91b063b1aff8498c0ac898f8a55fee62f69d0772a3220a7793f589b6ca03e228eea4327fde6dd03c03defbef
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libgfortran-16.2.0-9-any.pkg.tar.zst"
        SHA512 b0c1cbe28e6d9142b5b847de694e053d0902987dd2e0b963da3a79cd0f531ff7d446a108250c05c6621c723bf0e31a419c6b281214e548ee09c5751ef3364ea3
        PROVIDES mingw-w64-ucrt-x86_64-fc-libs mingw-w64-ucrt-x86_64-gcc-libgfortran
        DEPS mingw-w64-ucrt-x86_64-libgcc mingw-w64-ucrt-x86_64-libquadmath mingw-w64-ucrt-x86_64-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-gcc-libs-16.2.0-9-any.pkg.tar.zst"
        SHA512 f08701d5ecae9f0495e5e11183e989fe04838fb39510f2d517c53eac79a4f61f20bab8b393bb6f06a395510a919bea4b2c294472b5c971cbc422a883d3445341
        DEPS mingw-w64-ucrt-x86_64-cc-libs mingw-w64-ucrt-x86_64-libatomic mingw-w64-ucrt-x86_64-libgomp mingw-w64-ucrt-x86_64-libquadmath
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-gettext-runtime-1.0-2-any.pkg.tar.zst"
        SHA512 2dce24d8d7f548ea970751e0c57a03e6ea60b9a6b52c7ab8f07a6867d5593a0bcdfc1041d913df5dba7b2aeb713082ed55ae7c8b59e050066e5955e17f63ef81
        DEPS mingw-w64-ucrt-x86_64-cc-libs mingw-w64-ucrt-x86_64-libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-gmp-6.3.0-3-any.pkg.tar.zst"
        SHA512 ee703b96f3c4fddf877b5ab7657e3e64313facfc582b74a02348c046335cfb8bf5c46fc17f615f3c8f1bf9e8536d3ff9a5b0f0da7278f6802eb245b9850c9965
        DEPS mingw-w64-ucrt-x86_64-cc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libffi-3.8.3-1-any.pkg.tar.zst"
        SHA512 acf0572c16c38c3b0cb7afdc60ea36ce5e2a3497e689c10865e352dcc622f083ee09ef16f02fa2cc310054638ebc474c928c0339764460beeced277d9a8fa999
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libiconv-1.19.1-1-any.pkg.tar.zst"
        SHA512 2abc07a54059cd48571e9cee3466263d4ce91a9e915fb78818e03d6f113c403afbbb538f086ad83abfcb24285055cecebc2e4fbf543e37d120300245a29fe78f
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libsystre-1.0.2-3-any.pkg.tar.zst"
        SHA512 a2eb810be53f641804d980b8643f143cc3994d54e2e062b8dd46c2aa69fdf0a4b0881cfc8bd103785be27e35018c1e8d16c3fbff0da0aceb6a6f817f47b38c6b
        DEPS mingw-w64-ucrt-x86_64-libtre
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libtasn1-4.21.0-3-any.pkg.tar.zst"
        SHA512 704750f80af344d9cc18c1ba9c20aa034e5303841b418ec11605e3f56247c38036d9dea15aa69aa66b55a5e1ccf4a25a7ec97193471886c5c25cf7199a78af28
        DEPS mingw-w64-ucrt-x86_64-cc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libtre-0.9.0-2-any.pkg.tar.zst"
        SHA512 650d59eaa70e848d17957b35f1090fccd3970b6c7bd8d01366a320f2e7175a745f50fceddfc7d55d5a362a164ccd9991a4d7ecb513e9a2a6714048b921cdbc8e
        DEPS mingw-w64-ucrt-x86_64-gettext-runtime
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libwinpthread-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 d64da699addcd1e951dd22965c8e52f46e4304d5d687493c296bd92242b345f7869666870fb34efbaabf33e4219fe3b862245713ea5ab81fac2a9db43557834a
        PROVIDES mingw-w64-ucrt-x86_64-libwinpthread-git
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-mpc-1.4.1-1-any.pkg.tar.zst"
        SHA512 f821c04fad6e8ba541ab2ee09efa5c4fa78cdda6320aef9d47ad76b78f6b622dddf64a2ea6dcff660dc3bf35ff61dd72c72bb95d97577ce0ffeb788f3faab2d6
        DEPS mingw-w64-ucrt-x86_64-gmp mingw-w64-ucrt-x86_64-mpfr
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-mpdecimal-4.0.1-3-any.pkg.tar.zst"
        SHA512 96aba2ca195692504d44048907a9923926c7f8950ad50e5b651ed8be3cd8eb9a1cf186093d1099adc2aed363add0c27d8c4a498a8dde5aa510ab3598e590e9b0
        DEPS mingw-w64-ucrt-x86_64-cc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-mpfr-4.2.2-5-any.pkg.tar.zst"
        SHA512 7682e0a723b68956dd85a98488040c713090c21786305561c15861150b6aaa5fa3a7bb26c14dc0c8ae1af53caccd51569ee4303ea9ae2bbde91b56ac73fa9160
        DEPS mingw-w64-ucrt-x86_64-gmp mingw-w64-ucrt-x86_64-libgcc
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-ncurses-6.6-5-any.pkg.tar.zst"
        SHA512 03fa77f64daa003774e57e6e5ba227cd14a0b6ec2a928d6cf9572b4a722daaa51080f64d84f56a48a4871b539c811c5c37498f54b3175cdbcc262c5a577948ce
        DEPS mingw-w64-ucrt-x86_64-cc-libs mingw-w64-ucrt-x86_64-pcre2 mingw-w64-ucrt-x86_64-libsystre
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-openblas-0.3.34-1-any.pkg.tar.zst"
        SHA512 f67b03c4b1222428dbd82100dd92c4d6c3cc8d294ae3e13179d1a1a3deda51f434e5cd192d3c4b5a549b181a8056c5c0a080b7b936aaf022cfa5d9e4ca7c286e
        DEPS mingw-w64-ucrt-x86_64-cc-libs mingw-w64-ucrt-x86_64-fc-libs mingw-w64-ucrt-x86_64-omp
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-openssl-4.1.1-3-any.pkg.tar.zst"
        SHA512 bad205ba156e47edbe565479accc706de408fb94c37910955346d2f17defc0c4ff13bd28486f6c5a1dbb2cc22a974d95c3d61f63236205d5379d19fea6c47816
        DEPS mingw-w64-ucrt-x86_64-ca-certificates
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-p11-kit-0.26.6-2-any.pkg.tar.zst"
        SHA512 2e9eea41d66117d073cbe43c9546baf619f0027c64f790ad460139a1e3c9d6baa55c45e35833f250c3a0c764139a111bb508723dec533c0157e44ba59154d6a9
        DEPS mingw-w64-ucrt-x86_64-libffi mingw-w64-ucrt-x86_64-libtasn1 mingw-w64-ucrt-x86_64-gettext-runtime
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-python-3.14.11-1-any.pkg.tar.zst"
        SHA512 aaa07adc6a76f67f4e68f6f8c4a60cdcb183c27ef6c81ee92167a5325f0d51d399a90a88517ef2ac022cfa81caced74cf0b999d4c10da03f84c190b9dbbe621d
        DEPS mingw-w64-ucrt-x86_64-cc-libs mingw-w64-ucrt-x86_64-bzip2 mingw-w64-ucrt-x86_64-expat mingw-w64-ucrt-x86_64-libffi mingw-w64-ucrt-x86_64-mpdecimal mingw-w64-ucrt-x86_64-ncurses mingw-w64-ucrt-x86_64-openssl mingw-w64-ucrt-x86_64-sqlite mingw-w64-ucrt-x86_64-tcl mingw-w64-ucrt-x86_64-tk mingw-w64-ucrt-x86_64-tzdata mingw-w64-ucrt-x86_64-xz mingw-w64-ucrt-x86_64-zlib mingw-w64-ucrt-x86_64-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-python-numpy-2.5.5-1-any.pkg.tar.zst"
        SHA512 2016f4e956ac8d6de20297fb637e66fba12f609978f98a0fded67fa6488e391d9cc9aa8d7920bd752855d0de355677d07f998556eeeba463f0ba67288a99bf32
        DEPS mingw-w64-ucrt-x86_64-omp mingw-w64-ucrt-x86_64-openblas mingw-w64-ucrt-x86_64-python
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-readline-8.3.006-1-any.pkg.tar.zst"
        SHA512 0c65587a162f53c16185bdbfade4be697da0b7b9b4c9e12cdb58562bc33e6738fc3b6c8dc3d610a9de2ea100c37ff97549befca228a285ea447de9cdb319dbbe
        DEPS mingw-w64-ucrt-x86_64-cc-libs mingw-w64-ucrt-x86_64-termcap
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-sqlite-3.55.0-1-any.pkg.tar.zst"
        SHA512 787da01079d9e36364c6acd443d22f5a25680dfeb8e019b07483e17c8eed0bf4f394144ccc779f4cad54d787ffd5ee7a866fc860cbeae18c067933dba2db40d6
        PROVIDES mingw-w64-ucrt-x86_64-sqlite3
        DEPS mingw-w64-ucrt-x86_64-tcl mingw-w64-ucrt-x86_64-zlib
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-termcap-1.3.1-8-any.pkg.tar.zst"
        SHA512 ab4f579f76025e4c8e9ef6156501b198a207860d0e2afce7d2614422c8eff32916ee2ff1c0b64a03c7f2a5177e2866961fc624fbc23843e6f6155165b4489491
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-tcl-8.6.18-1-any.pkg.tar.zst"
        SHA512 b72725923a54601e10411114ab8400255b1a8995b381f38e7378cad4a706049139e713cb882453f2eae2d9de56d2a26476fba8a05b8c68e2c6cc418df3b62159
        DEPS mingw-w64-ucrt-x86_64-zlib
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-tk-8.6.18-1-any.pkg.tar.zst"
        SHA512 ea29631f2e7dc3bf3ddbcfe546460a25a4259dbba2a4db914621cf667368a2a28e912efb0fa06af3ac4c3c87f283f1e35f58b7b56dc93df99ca3624b44299e6c
        DEPS mingw-w64-ucrt-x86_64-tcl
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-tzdata-2026f-1-any.pkg.tar.zst"
        SHA512 c4f062554ee1cc29c90271f2e5fdf0c86388d4e1ee06163767b4162c02c10081721ff63d684aa775e72cac8d9f6529891962094e63a9d0c9675fb48cc3a06e34
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-xz-5.8.5-1-any.pkg.tar.zst"
        SHA512 1686237a611b8a3482ffe7ecd517540c183fe08301ad1a55594420c7cd00ad80aa3ea046a849055ecdb5da59700aaee34cbc774647c4cd8e7d9abfe84c8bde72
        DEPS mingw-w64-ucrt-x86_64-gettext-runtime
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-zlib-1.4-4-any.pkg.tar.zst"
        SHA512 653acb1f2c1cf36daf50fd5b9785619f5ed8945bfcfb6eac33f1c48c4ab02557d2537a2a30be09d349a928c0e280d3224138a420ec02b9e1efd935604ff4ef3d
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-zstd-1.6.0-1-any.pkg.tar.zst"
        SHA512 2d17d16a0d8a58018b9fe8cc66cb434c397a5ddd0c8e6dc906bbfd413d529d01d47c97798860c97844cdde070a5b3a932b92df0614f8a6333d83b6226bacf5ee
        DEPS mingw-w64-ucrt-x86_64-cc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-cc-libs-16.2.0-9-any.pkg.tar.zst"
        SHA512 6c65782d80764b61452a491c140810e09d7d4d7fc10f6fbccff86de949ddd004ea3377f552de22e3d4adc7b523d0aafe24e677b5cd1887d9171cb0b7dc2d4c70
        DEPS mingw-w64-ucrt-x86_64-libgcc mingw-w64-ucrt-x86_64-libstdc++
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libgcc-16.2.0-9-any.pkg.tar.zst"
        SHA512 8add0a5eae6bc6a06d6eba819009c8956963864aefcfecaabe7134782044475fd2d43e07ea02e26eed0d8780e3a3d8cf7873343086120a3ad907c43a0d2d73cf
        DEPS mingw-w64-ucrt-x86_64-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libgomp-16.2.0-9-any.pkg.tar.zst"
        SHA512 f6a7b9b7fd35622329c46edff0a513077313b19ca1e7728b920f30be2cbdec18b734943377c2e6c4eefd169bf1a772bd60c3b0b066497cab8f958848e7c02bf2
        PROVIDES mingw-w64-ucrt-x86_64-omp
        DEPS mingw-w64-ucrt-x86_64-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libquadmath-16.2.0-9-any.pkg.tar.zst"
        SHA512 bd945d9748078a8c1da91e1a40de8cbec64b01422f08cd9ea2cdb71273b264e79ebea152cd0204d7ed2c37e110b46c9886e5d44a4289a5d316fc35ca9950d32a
        DEPS mingw-w64-ucrt-x86_64-libgcc
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libstdc++-16.2.0-9-any.pkg.tar.zst"
        SHA512 685294c544c1e680fad881d216ab5cf57b3b35a46027c5973c1d153d8a4e55770842062485ca0e269c569bc1cd125f950dc5cf53db53236bd35c0a000ea29b36
        DEPS mingw-w64-ucrt-x86_64-libgcc mingw-w64-ucrt-x86_64-libwinpthread mingw-w64-ucrt-x86_64-tzdata
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-pcre2-10.50-2-any.pkg.tar.zst"
        SHA512 9c83a58530fe6ea64873211ec61ccfc52ca5e759e4a543112e05545ecbd06e0d003ec843e55809c072244bbeefea58a4a0d8f293476518aa8233d7f968401a7a
        DEPS mingw-w64-ucrt-x86_64-bzip2 mingw-w64-ucrt-x86_64-wineditline mingw-w64-ucrt-x86_64-zlib
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-libatomic-16.2.0-9-any.pkg.tar.zst"
        SHA512 35fa4c97d25f926ad6a38edfd5876bd15dccca09987410be08e4ca8ad678ce161dd70d4c3ea6b151de6037c0bab61a4eab851ff00f337d6aee378b2a8861a746
        DEPS mingw-w64-ucrt-x86_64-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-wineditline-2.208-1-any.pkg.tar.zst"
        SHA512 484fb5fd165fb7c868e055c79394db3070bdb20ea6db24d5e64fc156d451811298dfba633acb560145c19e13aeae7449caca1ae7af12799d69339adbfc76f9f4
    )
endmacro()
