set(VCPKG_BUILD_TYPE release)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO raysan5/rres
    REF 4d706d28b74de5ab2d985d131ea2ed8497de81fa # 2026-12-05
    SHA512 b779cec9eeea9d2108637d3e9940ae91d033be1fafa2f87e2e15049c3b284b96b14e506e8f043493ffc9309fb1de2ae91faee24f11bff914eebe3436a6e86fbf
    HEAD_REF master
    PATCHES
        fix-raylib-integration.patch
)

file(INSTALL "${SOURCE_PATH}/src/rres.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

set(copyright_files "${SOURCE_PATH}/LICENSE")
if("raylib" IN_LIST FEATURES)
    file(INSTALL "${SOURCE_PATH}/src/rres-raylib.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

    # Optional compression/encryption implementations included by rres-raylib.h
    set(raylib_external_files
        aes.c
        aes.h
        lz4.c
        lz4.h
        monocypher.c
        monocypher.h
        qoi.h
    )
    list(TRANSFORM raylib_external_files PREPEND "${SOURCE_PATH}/src/external/")

    file(INSTALL ${raylib_external_files} DESTINATION "${CURRENT_PACKAGES_DIR}/include/external")
    list(APPEND copyright_files ${raylib_external_files})
endif()

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

vcpkg_install_copyright(FILE_LIST ${copyright_files})
