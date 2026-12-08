set(VCPKG_BUILD_TYPE release) # header-only

vcpkg_from_github(OUT_SOURCE_PATH SOURCE_PATH
    REPO GreycLab/CImg
    # Using commit id becuase upstream likes to change tags
    REF 5a359b5b840892c49e97880ce691317163347f95
    SHA512 adfbd188ebb2342ac7db34299130a15839ada38a307e5c32669790144073e27fbd288318f5e017cb3632ace64904456fc241ba95bebada7448cc05efd3454730
    HEAD_REF master
)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
)

vcpkg_cmake_install()

vcpkg_install_copyright(
    COMMENT "Upstream does not bundle the CeCILL 2.1 agreement; plugins/inpaint.h contains the same dual-license notice as CImg.h. plugins/matlab.h does not specify an LGPL version; the manifest represents this notice as LicenseRef-LGPL."
    FILE_LIST
        "${SOURCE_PATH}/Licence_CeCILL-C_V1-en.txt"
        "${SOURCE_PATH}/Licence_CeCILL_V2-en.txt"
        "${SOURCE_PATH}/plugins/inpaint.h"
        "${SOURCE_PATH}/plugins/matlab.h"
)
