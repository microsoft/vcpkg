vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO thorvg/thorvg
    REF "v${VERSION}"
    SHA512 0aae531b2cca743b7b886093e6abf2aea5bca0fde1f06e66761fc980e105ffd939adec286192aa26cf84455a544a728fba92cb447b05f25c5acdd26980fa21eb
    HEAD_REF master
)

vcpkg_configure_meson(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        # see ${SOURCE_PATH}/meson_options.txt
        -Dstatic=true # Use static modules
        -Dengines=['cpu']
        -Dloaders=all
        -Dsavers=all
        -Dsimd=true
        -Dbindings=capi
        -Dtests=false
        -Dstrip=false
        -Dextra=['']
    OPTIONS_DEBUG
        -Dlog=true
        "-Dbindir=${CURRENT_PACKAGES_DIR}/debug/bin"
    OPTIONS_RELEASE
        "-Dbindir=${CURRENT_PACKAGES_DIR}/bin"
)
vcpkg_install_meson()
vcpkg_fixup_pkgconfig()

foreach(header IN ITEMS thorvg.h thorvg_capi.h)
    if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
        vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/thorvg-1/${header}" "#ifndef TVG_STATIC" "#if 0")
    else()
        vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/thorvg-1/${header}" "#ifndef TVG_STATIC" "#if 1")
    endif()
endforeach()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE"
    "${SOURCE_PATH}/src/modules/png/static/load/tvgLodePng.h"
    "${SOURCE_PATH}/src/modules/webp/static/LICENSE"
    "${SOURCE_PATH}/src/modules/lottie/rapidjson/LICENSE"
)
