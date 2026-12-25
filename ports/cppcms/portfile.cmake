vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO artyom-beilis/cppcms
    REF "v${VERSION}"
    SHA512 7185a31e10f7cbbb76f0196ad1a248692e6dc644805ee483c635bea5fd44ecf8cd840c8b9ebce07e6c6bdb59059c8428101e433d7f76d098159081d420bc2299
    PATCHES
        dependencies.diff
        dllexport.diff
        no-tests-and-examples.patch
        fix_narrowing_error.patch
)

string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "static" DISABLE_SHARED)
string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "dynamic" DISABLE_STATIC)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DCMAKE_CXX_STANDARD=17
        -DPYTHON=:
        -DUSE_WINDOWS6_API=ON
        -DDISABLE_SHARED=${DISABLE_SHARED}
        -DDISABLE_STATIC=${DISABLE_STATIC}
        -DDISABLE_GCRYPT=ON
        -DDISABLE_ICONV=ON
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()

file(MAKE_DIRECTORY "${CURRENT_PACKAGES_DIR}/tools/${PORT}")
foreach(script IN ITEMS cppcms_tmpl_cc cppcms_run)
    file(RENAME "${CURRENT_PACKAGES_DIR}/bin/${script}" "${CURRENT_PACKAGES_DIR}/tools/${PORT}/${script}")
    file(REMOVE "${CURRENT_PACKAGES_DIR}/debug/bin/${script}")
endforeach()
vcpkg_copy_tools(TOOL_NAMES cppcms_scale cppcms_make_key cppcms_config_find_param AUTO_CLEAN)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/MIT.TXT"
    "${SOURCE_PATH}/THIRD_PARTY_SOFTWARE.TXT"
    "${SOURCE_PATH}/src/base64.cpp"
    "${SOURCE_PATH}/src/md5.cpp"
    "${SOURCE_PATH}/private/md5.h"
    "${SOURCE_PATH}/private/sha1.h"
    "${SOURCE_PATH}/booster/LICENSE_1_0.txt"
    "${SOURCE_PATH}/booster/booster/intrusive_ptr.h"
    "${SOURCE_PATH}/booster/booster/traits/enable_if.h"
)
