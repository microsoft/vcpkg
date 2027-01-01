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

    list(FILTER arg_PACKAGES EXCLUDE REGEX "^mingw64")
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
        "${path_to_root}/mingw32/lib/pkgconfig"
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
        URL "https://mirror.msys2.org/msys/x86_64/autoconf-wrapper-20261107-1-any.pkg.tar.zst"
        SHA512 444332180a495ca9b58ab3f591dc70c8d6d26e276ebf4345ca4e36efa863a3cda7782e60327b5f5d26064ac19cf0c01128d9cb032e57cfb130e8818a6061c8ce
        PROVIDES autoconf
        DEPS bash sed autoconf2.73 autoconf2.72
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/autoconf2.72-2.72-4-any.pkg.tar.zst"
        SHA512 d164e3089d0a8836e5fee2d8f9d625eb42e1730db2a3b0155bc412b89301f6246609c5e4343d5d14df33d446a934ccf48777f35c3a6cb02de63b60223eacdf9e
        DEPS awk bash diffutils m4 perl sed
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/autoconf2.73-2.73-1-any.pkg.tar.zst"
        SHA512 e8253f3a03f4c06a74cc04cc965a985ffa5c26d804c499dbeb5ba7182855b0f75206173f3dc886dbdba3e8b3704aee72aa9b0c501da11000f824e4f786134151
        DEPS awk m4 diffutils bash perl sed
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/autoconf-archive-2026.12.26-1-any.pkg.tar.zst"
        SHA512 3ae247bf6033456d7c38772503e6e7443ad70b04e0ce23a9eb38f5c78a1086b834909c49eb98fd5e5aaeca6c71a474989e0f24a2a82ec539091ebe12b575461b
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
        URL "https://mirror.msys2.org/msys/x86_64/bash-5.3.20-3-x86_64.pkg.tar.zst"
        SHA512 ce0f3452bd199644839df8ba94d492f2a0f28242024a078a607f52639bf80052f64ef6ad4e331ed7df3ebbc98e864109a3eaffa4e4c886b1c5d9ad8ba17bacd6
        PROVIDES sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/binutils-2.47-2-x86_64.pkg.tar.zst"
        SHA512 f52752db6765b5a51b92215ea96b4db6cec4ecb44b1a700141fd41418392d6ba1b413453457b4dea9dc2313519122976c8d4e379dfa1a0d0c2cbd033dc2f0d41
        DEPS gcc-libs libintl libzstd zlib
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/bzip2-1.0.8-5-x86_64.pkg.tar.zst"
        SHA512 a9a508633fb454c94b36500216bf3753825bd8bec4ce8e093879ab525d5743eb9a5a2345e0bc23cdd24ea4b32a0ac211bf6b3a7b2a8a627546704156f9156e2f
        DEPS libbz2
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/coreutils-9.0-1-x86_64.pkg.tar.zst"
        SHA512 ae6b40ffa166d145775932ccecd1ccf0c05979b6369c52e50ae9e2da430a03c1a2ea380bceb1dbca1e6a7fe8082502673a08c9724ac809f3c11c247fd3d370f5
        DEPS libiconv libintl gmp
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/diffutils-3.12-1-x86_64.pkg.tar.zst"
        SHA512 9b486fa45e827392eda39cff268530b0f3bdc5cc80881b55ae610828f861e6a63b790f395976277085b469423264ade705e5a0ecdf7b22fc8c017fc3d90acc78
        DEPS libiconv libintl sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/file-5.48-3-x86_64.pkg.tar.zst"
        SHA512 aa00802ae805699ea2685bcd497a4c5df9b18025157a7092158b1a39e3c0873a6423b7f68636f771776976cecb3508789de4fc2394116c6054389b1134524fe9
        DEPS gcc-libs libbz2 liblzma libzstd zlib
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/findutils-4.11.0-3-x86_64.pkg.tar.zst"
        SHA512 71b5ff5fd2bc510fbc51d20ba3979b4ed143a004f7702657a2028c4845ce68a5733d1e273ccb3d51a882b331c88082f2c4d1f7e0454a5d8ba28b326f6b4a9981
        DEPS libintl libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/gawk-5.4.2-1-x86_64.pkg.tar.zst"
        SHA512 31fdd404aba9c8424cb1d7654ae2cc7f227266029d60d6efadbe3710b1851dec42a62717b236f5330b13898da8561af46f980965dd516f4f72efa3372a652c47
        PROVIDES awk
        DEPS libintl libreadline mpfr sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/gcc-libs-16.2.0-1-x86_64.pkg.tar.zst"
        SHA512 77d2d3a7567028dbf2755583aa8aceb999a4f9e8f9d75552076a4219ef0e7290993d4947fb6e27eec0767d2e5ae43b0c7eba054143fcf4bc0a65cffba21c1854
    )
    # This package shouldn't be a here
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
        URL "https://mirror.msys2.org/msys/x86_64/libbz2-1.0.8-5-x86_64.pkg.tar.zst"
        SHA512 96a0a12d1a888d5e46e7fc28a39e2b20ed74992d9866b99d7f9bbc0c5c92ad1e88e55fd4b17006d59de62af81a71831a5499cdd3243b92a8134d1e5354c3bb7e
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libiconv-1.19.1-1-x86_64.pkg.tar.zst"
        SHA512 24f0e184cbecfe3d084e5b6522ebe95e15f2aea7b335dccb3a94b18936d5048043d1a4c3c16f358e96e88b95d39f6bf4635c85d92212b0e5f36b93a5db140898
        DEPS gcc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libintl-0.22.5-2-x86_64.pkg.tar.zst"
        SHA512 4c34cc78d9418e26cd8b65d00e35cc015972ceafcc365d819ea71eaeee619f8c392ab965d7071e9b6045a0d68b5c22b2647d95581502314a041932b6234ca7ef
        DEPS gcc-libs libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/liblzma-5.8.5-1-x86_64.pkg.tar.zst"
        SHA512 b63f461bc78ceca3fb433831cd3cf7a206f1d25c8c38481251aac317652a4c142e58e063998a7b098b03defa98619a131b1cbfb985921f9d3e10c390919ce974
        # This package installs only a DLL. No extra deps.
        DEPS # gettext libiconv sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libpcre2_8-10.50-1-x86_64.pkg.tar.zst"
        SHA512 5a67bf4d09143eade5500873d63be4c9fc6f6f40ab79171426616289ed0f654b3a39b0a1656b7b57cbeae709cc482b1a79f87ce2478123cbc2f21eb3d8a52c2c
        DEPS gcc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libreadline-8.3.006-2-x86_64.pkg.tar.zst"
        SHA512 1ce12ff3917f9fb8b5142acc8da7b611be8d8b1c00097ac02fc4691da30f5c76fb12db1c3f931b5cf81f2dad40674989e38dbdba93d3c9767db3659c0ea6eef1
        DEPS ncurses
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libtool-2.6.2-2-x86_64.pkg.tar.zst"
        SHA512 87da258d5f5d75fbb144a4e3e054cde937ccbbed371ab0c796ae1c12703be74524a2e6ab64367565b43d24300a738ca0f1772b7058eb2f9bbd14f9e0207f1b28
        DEPS bash
             # extra deps which are really needed
             awk findutils grep sed tar
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libxcrypt-4.5.2-1-x86_64.pkg.tar.zst"
        SHA512 98b775bc22fe120846b60353483f3ce8f9aacb33941392a49c96720e0217a76ee44cf867dcd61055d65933e0eae157af6d99bcd2221ab512de876030d76ccb9a
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/libzstd-1.6.0-1-x86_64.pkg.tar.zst"
        SHA512 bbc1bcff41d6b94560c6a4116f1c7c64f91135eeb29f061a6c33ff67d82dfd6326eadb4f8d751fa27eca45c6d23ae5cc4620085a3da95b7b24f064af0d8db43b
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
        URL "https://mirror.msys2.org/msys/x86_64/mpfr-4.2.2-2-x86_64.pkg.tar.zst"
        SHA512 3909e18459e08444bbb3d5b01e182ef7943ee465c1a349347ef983a8551271f180e509f6d344178a0c1ae2e2b6c93a564c85e5f3d290a87b0b1513706afc1c8f
        DEPS gcc-libs gmp
    )
    if(X_VCPKG_USE_MSYS2_RUNTIME_3.4) # temporary option, for Windows 7.0 and 8.0, or in case of regressions
        z_vcpkg_acquire_msys_declare_package(
            URL "https://mirror.msys2.org/msys/x86_64/msys2-runtime-3.4-3.4.10-5-x86_64.pkg.tar.zst"
            SHA512 069fa1be3c7dafc2eb2d6a53af2782ef96eca2456a1e26024f52ec6ce21306bd4640d2caa301e8c6898a7ea85781ed67505c1f17cffc4e2f5114114047e4c10f
            PROVIDES msys2-runtime
        )
    else()
        z_vcpkg_acquire_msys_declare_package(
            URL "https://mirror.msys2.org/msys/x86_64/msys2-runtime-3.6.12-2-x86_64.pkg.tar.zst"
            SHA512 76fff20a87f7920418c1ff70c2a6e1629b40ecd9553fac9df77c01a255ea589c276eddcae632ce1861267982c7a1a5ba422156f1d95365b504dad44a4f0b8878
        )
    endif()
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/ncurses-6.6-3-x86_64.pkg.tar.zst"
        SHA512 f3ff8f5c266cf61c27d1280a89a0ccc16a1bf736dcc92651c6debbf44982b718449b28d1618935c9d5ce1abedc8d798e19f1b49cae263f360ebfd25ead089e68
        DEPS gcc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/patch-2.8.1-1-x86_64.pkg.tar.zst"
        SHA512 76b7015b5b7544e57d792777ae8e2f46e62e8b1dc205874949825e41c18096301cf4ab9c3b5b178ba5279e4d34120e7b77a0e2b1a66ea1ca0dc4f0cff53e658e
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/perl-5.44.0-1-x86_64.pkg.tar.zst"
        SHA512 d071965cd3e8360d4e0ab635f3a6617d3bac4c0d05d1fd95b711961402a41312b03f27f0e0f1fcecbf52272762fbfb009d57b20d310ccffdb025d4a0d07cd39b
        DEPS gcc-libs libxcrypt zlib coreutils sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/pkgconf-3.0.12-1-x86_64.pkg.tar.zst"
        SHA512 7cb5fbf3fce109fd437b793e16d04f6ce91cb7f64d5845182496ee05c2cb987623e9264edd19449b0028433f6043edbb39d0e5354bee537ee83987ebd1381022
        PROVIDES pkg-config
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/sed-4.10-1-x86_64.pkg.tar.zst"
        SHA512 16e2c376d08ddf28439f3bd969291af9dd2b0fcc2ba6a0c03eeb70feec1b6c3beb5238f06e644971ec950bf83987359d6c1fdd4b858ef26b221412dede5bc219
        DEPS libintl sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/tar-1.35-3-x86_64.pkg.tar.zst"
        SHA512 73ad6a144c259368f4307b9570b8dd6faf57b2c3fc5af32e311621edc757efa33d99abdb26aecad682f91eee11414c9e5b9b104bb028a58a952b1f736b4cbc2e
        DEPS libiconv libintl sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/texinfo-7.2-5-x86_64.pkg.tar.zst"
        SHA512 7198b3818da0d236464542170bf0a66231df747256cdab7578d8b5c006fe5b3353c38603215f614ffbe8fcf1ef7347702c6c60ce224b710d9cdd542eb2ff9f23
        DEPS perl sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/unzip-6.0-7-x86_64.pkg.tar.zst"
        SHA512 8b073d1c45479f56564be2e60b25ad4a9f0d2b73538ccdeb96e14abf040b66258c0de8a4c22fc07c330eb3cbccd380bc1fb88e51ecff01341334a6f6497892e0
        DEPS bash libbz2
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/which-2.26-1-x86_64.pkg.tar.zst"
        SHA512 203b55902e6a66f9d9960a2c19ef49dbbd64acb0fc8984546c9f02e7bd1392469600ef72baa010f59369bb0e382b831b66ba2d43d13aa46519a87016813b86e0
        DEPS sh
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/xz-5.8.5-1-x86_64.pkg.tar.zst"
        SHA512 79e2793dd67d3bc4a02dea4ec7408654c2d26c4b99eb0add72fd679d6f3324c2d5d61e4e8f5ba7193ad2eb211c22ec7466a11a6caec31f5572adc67e941a4138
        DEPS libiconv libintl liblzma
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/zlib-1.4-1-x86_64.pkg.tar.zst"
        SHA512 875baaee36930ea5589e6eac9bb5b7f2211a39833434245cfb667382e35b2dcbec0591942479abd9b0d5991d9a5fffff40b3d7563bc8129725a043d665024703
        DEPS gcc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/msys/x86_64/zstd-1.6.0-1-x86_64.pkg.tar.zst"
        SHA512 15f91bb91b432f1299ea76e5542043b4f0d011257287ba32a5598af601e1438698e5444ae2ad893be80ad3cdb1d2e01fddaa803919158b91aca71af0012dc664
        DEPS gcc-libs libzstd
    )

    # mingw64 subsystem
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-bzip2-1.0.8-4-any.pkg.tar.zst"
        SHA512 5fee7c1e9b76accb3830b13daee90b783f2d8f105d7904ca901b225e16bbfe71f97508b311fc72bdf234dbc752f857bbfe129531cca9e4b78a74c93121b17e73
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-ca-certificates-20261123-2-any.pkg.tar.zst"
        SHA512 4c36f566034b737e2a50153ca68b89a5bcb04b0491c88fad2892f91c4c42409b02fa28c3b46ee4b78b8398ba31a027f03aa58c50f79587d5c8b260e064fbc1c7
        DEPS mingw-w64-x86_64-p11-kit
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-cc-libs-16.2.0-9-any.pkg.tar.zst"
        SHA512 a2b1d990e6856f62dde85b8b6c36449b70b4c74ecb82f9ccae545d6839db85af5e6b1d50c0d9c2c46dd6b5aaa26eb2ab33493f80d7ee7b7ddc99347d18ea2da4
        DEPS mingw-w64-x86_64-libgcc mingw-w64-x86_64-libstdc++
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-expat-2.11.0-1-any.pkg.tar.zst"
        SHA512 0cc286152c21fae20e8bb97a32ce124432280830ee028aba727e767b4c293867aa745ffb8f4c421c49c291527f90fa4d68f52dae20ff49c5b0fc6cf262da718f
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libgfortran-16.2.0-7-any.pkg.tar.zst"
        SHA512 869dbe4865c99cc26e5fbfbf4cfc04b350b8e06472bb04a97c7957fccde657aaaf76e60a64aab0bc3f36f3c6dc379cfca8631310d4b1fdf205523cbdc261c2fe
        PROVIDES mingw-w64-x86_64-fc-libs mingw-w64-x86_64-gcc-libgfortran
        DEPS mingw-w64-x86_64-libgcc mingw-w64-x86_64-libquadmath mingw-w64-x86_64-libwinpthread mingw-w64-x86_64-libquadmath
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-gcc-libs-16.2.0-9-any.pkg.tar.zst"
        SHA512 d4bbcbf522a0e15d1744d96abe3aa3ae7a8e10194656fd72af639e868eb026ca8d83255219438055a00aca932772a9dd9fa7c4f2683af36e56d6f9ef69f16dd5
        DEPS mingw-w64-x86_64-cc-libs mingw-w64-x86_64-libatomic mingw-w64-x86_64-libgomp mingw-w64-x86_64-libquadmath
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-gettext-runtime-1.0-2-any.pkg.tar.zst"
        SHA512 2a35647f017f735382a4dee55386c54fe2ce2ba90ff26c5c174c57cd0ec23ed04704341de11199efc5d919968ae0897f409b5e19cec3171c1ff9c246a43c6273
        DEPS mingw-w64-x86_64-cc-libs mingw-w64-x86_64-libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-gmp-6.3.0-3-any.pkg.tar.zst"
        SHA512 d1da2d18e80bcce8fe3e53501b23fab98bf3fe3e0d265a0992ff533ce428f4678cf4c70e1daa0145ab5d1dd38b59ee992f81bb19a0d474b5fa6b8dbda2b42146
        DEPS mingw-w64-x86_64-cc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libatomic-16.2.0-9-any.pkg.tar.zst"
        SHA512 872bca0c0f2e0c6ac474502c245196d92150476b13fbd54e48c5474d9c86fc209f19e83a13e2dd29104c49ca319ff5645c663428fe72d06a523ee62a9675bebe
        DEPS mingw-w64-x86_64-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libffi-3.8.3-1-any.pkg.tar.zst"
        SHA512 e7ce25f63f8115a6ff82101bd511a0ffc747a1d9181348e9646b24fd25ff74cdd4b07370eddca2ad9443d8ded8092780e84d617eb3a3253c14c3594cc9b96567
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libgcc-16.2.0-9-any.pkg.tar.zst"
        SHA512 b534dd07cd4ae801b9ebdf85a31caaa1499d980543e8f1707042516b8acac0ea0dcf582882acce1abdfbf6449844bce8e375467543617257c6115597798b5fcf
        DEPS mingw-w64-x86_64-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libgomp-16.2.0-9-any.pkg.tar.zst"
        SHA512 cc20c4f1227af2f8bbf5a4c6d212af97080d71bed6343632a55ccf8f82b146e2a07d5a6f639d3ff20f8cb6382564c61de2ede8720c5dd2a3c9a3ee924b540ecd
        PROVIDES mingw-w64-x86_64-omp
        DEPS mingw-w64-x86_64-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libiconv-1.19.1-1-any.pkg.tar.zst"
        SHA512 e20ff479ebc9f0edc01d9264a6df43d7d7d1cac686b86ea501a07f18c93db35db37972622f07ca7d68756986e7d5141afe20562141c6255d22709627c4dbb969
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libquadmath-16.2.0-9-any.pkg.tar.zst"
        SHA512 a286ca7da244f691cb55f9508db0e91a731a913e7bc52510949a9cac53036481870bc622d29551215b20134c84097ad8014dda25600f038f22f15ef582597bc5
        DEPS mingw-w64-x86_64-libgcc
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libstdc++-16.2.0-9-any.pkg.tar.zst"
        SHA512 746cd8d8b6d9785fcbb97515758891e59b7da50a99ffce0f63e9255a165be34b730e1cb268d0dc8d2d78b63d4f3482824fb787f5adeb027d45f1e8fed185d94c
        DEPS mingw-w64-x86_64-libgcc mingw-w64-x86_64-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libsystre-1.0.2-3-any.pkg.tar.zst"
        SHA512 27e1558030c4fe852c692450bcd7815336fa285468d4e2ee20b3c7ab01fac2602da88398b660e5ab41c655ab1f2968b676e586e288c43912d4dd37cd26322de2
        DEPS mingw-w64-x86_64-libtre
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libtasn1-4.21.0-3-any.pkg.tar.zst"
        SHA512 d6430be3c49ab076067bf6099fb80b1d6d0c1f9170d894c326e8fcae9080a164b1955e427e1bba45b23317f37c159c8b3f657aa053e0cb2ca9ff8109fbdb0b28
        DEPS mingw-w64-x86_64-cc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libtre-0.9.0-2-any.pkg.tar.zst"
        SHA512 e2ed8902c7a793ae71643c8063682beceb6f67ab8ad2781e50e6abee9ff9d6259ca5e3d94d7bbca3f011051e85912079576dfebffd1c8a584ef180658ee49e38
        DEPS mingw-w64-x86_64-gettext-runtime
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-libwinpthread-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 9f9f5a60509df0ab9fbb18270e059a043e85288aa8713a222dc666e5716ae13ad35a8f18636ec4c5a7f4e44cfed6c050eddc5c34d91b8a5babe5d50736c3c97c
        PROVIDES mingw-w64-x86_64-libwinpthread-git
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-mpc-1.4.1-1-any.pkg.tar.zst"
        SHA512 f50af1f29dbd617c1accd30f625197b5efdd56a820daeeeef5b04ccfc50bd58327065b181dbc2a95ade7607c40f2d592427281596db2554897ee6986f440946d
        DEPS mingw-w64-x86_64-gmp mingw-w64-x86_64-mpfr
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-mpdecimal-4.0.1-3-any.pkg.tar.zst"
        SHA512 eb6eba753d58aef296b2c05759f6df5733e9e1e667583fb52c9e7c6387ede9a617ac2940efc525af739c0884c45b32289d0474727fe156d35b226c2518a1f30b
        DEPS mingw-w64-x86_64-cc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-mpfr-4.2.2-5-any.pkg.tar.zst"
        SHA512 caf558db818fbdb8aa877768e0ae51ca97294b0998588c8fdc274a300074b0a85153189ebe5b558a4c835eae1452c3d28c5ef5c5cb34055541042941eb7a5749
        DEPS mingw-w64-x86_64-gmp mingw-w64-x86_64-libgcc
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-ncurses-6.6-5-any.pkg.tar.zst"
        SHA512 aa65809ecd555072fa71aa84181a6ae6f9e7d83e3b65376f593641049a008313dc26e1dc3ac440e5e62d450159419be678d9788fd20d2fc3cc0edb0bce7c6c9a
        DEPS mingw-w64-x86_64-cc-libs mingw-w64-x86_64-pcre2 mingw-w64-x86_64-libsystre
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-openblas-0.3.34-1-any.pkg.tar.zst"
        SHA512 8356d5f5138e00314b187df6609b7a82f1f7ab015ff8cc7b8560e4c0bf556540247a636745ef7997027649f0864d35a3de9b1761683dd7da18125326fe82c229
        DEPS mingw-w64-x86_64-cc-libs mingw-w64-x86_64-fc-libs mingw-w64-x86_64-omp
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-openssl-4.1.1-3-any.pkg.tar.zst"
        SHA512 93fbf6c8d65c40fca09cc9efbdbc0fae257d1c00ce9cee789163c30925973823807dc3a18125314ae4b3574816b597222d10329023b9a397c7b0576227756864
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-p11-kit-0.26.6-2-any.pkg.tar.zst"
        SHA512 db4bbb12ba6f37da98b4a74f565752c802defa103fe2130c158dc83eb3b84cb6472b3d3fae87e68344c9f0b220f0799bd51544faa753f8ceaf3339dd8fc6c8fb
        DEPS mingw-w64-x86_64-gettext-runtime mingw-w64-x86_64-libffi mingw-w64-x86_64-libtasn1
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-pcre2-10.50-2-any.pkg.tar.zst"
        SHA512 f6e99b1902545688e0613fe2698e80145785c0efd56be66213bcaa1af086202826b06210838c0d71277834d4c4cde3c526ad394a7c5b88d7ecb930c288affa9e
        DEPS mingw-w64-x86_64-bzip2 mingw-w64-x86_64-wineditline mingw-w64-x86_64-zlib
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-python-3.14.11-1-any.pkg.tar.zst"
        SHA512 c0bb661cc82ceaeaa718f87ca9d2d7254d23290495d1495d4cc08f9188bf2c586c0ed2a22895660c62967091533f28df0fc831ba2b4248885eb638fc52264a02
        PROVIDES mingw-w64-x86_64-python3 mingw-w64-x86_64-python3.14
        DEPS mingw-w64-x86_64-cc-libs mingw-w64-x86_64-expat mingw-w64-x86_64-bzip2 mingw-w64-x86_64-libffi mingw-w64-x86_64-mpdecimal mingw-w64-x86_64-ncurses mingw-w64-x86_64-openssl mingw-w64-x86_64-sqlite mingw-w64-x86_64-tcl mingw-w64-x86_64-tk mingw-w64-x86_64-zlib mingw-w64-x86_64-xz mingw-w64-x86_64-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-python-numpy-2.5.5-1-any.pkg.tar.zst"
        SHA512 afd07624ce79a4b4f9f6b763b53587ac13a876f7d2a7e497999b3f4bce458bd4cc0560c2b359f7a60656041261ab0133e8cef166a612a2c98e513eecab9d6b08
        DEPS mingw-w64-x86_64-omp mingw-w64-x86_64-openblas mingw-w64-x86_64-python
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-readline-8.3.006-1-any.pkg.tar.zst"
        SHA512 cbb3d23e7eb8442ad285c5bec12bc7f22a40b49e19e47598123f3cf9803cba17b662ad11d0967d83af18df660db1004a5b45613a1e1ad2f54a15d9a4fb968472
        DEPS mingw-w64-x86_64-cc-libs mingw-w64-x86_64-termcap
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-sqlite-3.55.0-1-any.pkg.tar.zst"
        SHA512 ce156ad68ff576673a6dee9742e76446bc29c39723b2a9b795cfa18ce9dc852f4053f0ef64ca734beffb1144db0cd71944718d1f63a6edcc4a375bd434c0b949
        PROVIDES mingw-w64-x86_64-sqlite3
        DEPS mingw-w64-x86_64-tcl mingw-w64-x86_64-zlib
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-termcap-1.3.1-8-any.pkg.tar.zst"
        SHA512 0d9ac6101a5001a84d42678e7fe24addda803fca27c9ec7ad6b6032b4656fa92aec1952bfb8867d0e1e85ed5965d419b3b244e4f8286d62a0c55a1c475abb388
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-tcl-8.6.18-1-any.pkg.tar.zst"
        SHA512 27cfe4f5930f2ed920e34d76c3d81313fe76d232986b913147c40fd9c2253cfa65efa60bfcd25a0b37f5fdf8815763303a3179d2baaed15255691424bddb5ebe
        DEPS mingw-w64-x86_64-zlib
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-tk-8.6.18-1-any.pkg.tar.zst"
        SHA512 810b1ae68153604d33afbf9b8a9ec08645fecfc02b9f159a8ce20ba1bd27551496d74f9bfea5efc68d860f950cfa722700f3f87f0b1c027d6d6e0206fa1bc6cf
        DEPS mingw-w64-x86_64-tcl
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-wineditline-2.208-1-any.pkg.tar.zst"
        SHA512 9fb577234cf327d949c69c6e38f980b16dacb15e12b3d3d37fd84e69d2ecae8d24ba29ac1e0a351f69e4c7eff5f6ff4518a298a6f0c99e8f685c37e173d7097c
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-xz-5.8.5-1-any.pkg.tar.zst"
        SHA512 86997a3382a6f421a01a7c195a06dd9293cbe0f85c29ce144437d4e768558be6b2e9b52d123903d9e2b3691c1bcbabcd39e0df88e7e0aae43be43b40a201f685
        DEPS mingw-w64-x86_64-gettext-runtime
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-zlib-1.4-4-any.pkg.tar.zst"
        SHA512 6088314b73f32bfd13c77be4f2e8e5fd689456456bb3707bf97cc592479ddd83c5d8fdc234eb1be3b137c27dc97e50e8cbfb9c0539c6484a07ac27e28bcc3bbb
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-zstd-1.6.0-1-any.pkg.tar.zst"
        SHA512 f0aab6d3088c99e4617d50ebfdd2b3e8107e7850479069ee0c51e765380dc87dae9c138594c7e2d8ac5671d90d319e1a6a8faf374f937c3b6743312c74a674f2
        DEPS mingw-w64-x86_64-cc-libs
    )
endmacro()
