# Frei0r dlls are MODULE librarys that are meant to be loaded at runtime,
# hence they don't have import libs
set(VCPKG_POLICY_DLLS_WITHOUT_LIBS enabled)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO dyne/frei0r
    REF "v${VERSION}"
    SHA512 d714667bcd57038e5c61bedba56b4b4da9aa227bf5e30b77f169c866563f6ba72d83e0983277896e5a1853cfda6f73829efbb69020548d1b931bf86db53827c2
    HEAD_REF master
    PATCHES
        001-fix-defs.patch
        002-install-dlls-to-bin.patch
        use-system-stb.patch
        only-install-bundle-h-with-bundle.patch # https://github.com/dyne/frei0r/pull/356
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    INVERTED_FEATURES
        cairo   WITHOUT_CAIRO
        opencv  WITHOUT_OPENCV
        opengl  WITHOUT_OPENGL
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DFREI0R_VERSION=${VERSION}"
        -DBUILD_TESTING=OFF
        -DWITHOUT_GAVL=ON
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()

vcpkg_copy_pdbs()
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

set(copyright_files
    "${SOURCE_PATH}/COPYING"
    "${SOURCE_PATH}/src/filter/3dperspective/3dperspective.c"
    "${SOURCE_PATH}/src/filter/flarefx/flarefx.c"
    "${SOURCE_PATH}/src/filter/kaleid0sc0pe/sse_mathfun.h"
)
if("opengl" IN_LIST FEATURES)
    list(APPEND copyright_files "${SOURCE_PATH}/src/filter/shadert0y/readme")
endif()

vcpkg_install_copyright(
    FILE_LIST ${copyright_files}
    COMMENT "The upstream release includes the GPL-2.0 text in COPYING, while individual plugins are licensed under GPL-2.0-or-later, GPL-3.0-or-later, LGPL-2.1-or-later, LGPL-3.0-or-later, Zlib (in kaleid0sc0pe), and (when the opengl feature is enabled) GPL-2.0-only (shadert0y). The full GPL-3.0, LGPL-2.1, and LGPL-3.0 license texts are not included in the upstream release and can be obtained from https://www.gnu.org/licenses/gpl-3.0.txt, https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt, and https://www.gnu.org/licenses/lgpl-3.0.txt."
)
