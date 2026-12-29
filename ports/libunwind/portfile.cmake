vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO "libunwind/libunwind"
    REF "v${VERSION}"
    HEAD_REF master
    SHA512 b3978cdc0ec67c77a5ab2978d3f8dea3837e7a403075495ce09e68ed1a8748068b7bc1b2b28aa399ae79c81eed2e83d5fb2f72cc4d3938008897945cb377689c
    PATCHES
        liblzma.diff
)

vcpkg_find_acquire_program(PKGCONFIG)

set(options "")
foreach(feature IN ITEMS coredump ptrace)
    if(feature IN_LIST FEATURES)
        list(APPEND options "--enable-${feature}")
    else()
        list(APPEND options "--disable-${feature}")
    endif()
endforeach()

vcpkg_make_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    AUTORECONF
    OPTIONS
        ${options}
        --disable-documentation
        --disable-tests
        --disable-zlibdebuginfo
        --enable-minidebuginfo
)
vcpkg_make_install()
vcpkg_fixup_pkgconfig()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
