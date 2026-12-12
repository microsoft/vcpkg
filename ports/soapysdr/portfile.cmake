vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO pothosware/SoapySDR
    REF "soapy-sdr-${VERSION}"
    SHA512 f9069e9a823c4892b7f20af30e102bcacadc2ca75978833b52bd5b26d636af8c1cbbf84ac95828683fc5d768b2f0619b1ced137f1f84fa384d1df9a5b06608b8
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DENABLE_DOCS=OFF
        -DENABLE_APPS=OFF
        -DENABLE_PYTHON2=OFF
        -DENABLE_PYTHON3=OFF
        -DENABLE_LUAJIT=OFF
        -DENABLE_CSHARP=OFF
        -DENABLE_TESTS=OFF
        -DCMAKE_AUTOSET_INSTALL_RPATH=OFF
)

vcpkg_cmake_install()

vcpkg_fixup_pkgconfig()

if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_MINGW)
    set(config_path "cmake")
else()
    set(config_path "share/cmake/SoapySDR")
endif()
vcpkg_cmake_config_fixup(CONFIG_PATH "${config_path}")

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE_1_0.txt")
