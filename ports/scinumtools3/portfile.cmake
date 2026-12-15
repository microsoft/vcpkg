vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO scinumtools/snt3
    REF v0.12.0
    SHA512 f04fd20c119a2386194cfaed858c5645533ad2a379419c0ce6c717e72287f308ad0c8695d9ef599203a6bbe4c0c59837d0fc6ebf93ea87adf6b0e676e8b667e3
    PATCHES
        use-vcpkg-nlohmann-json.patch
        use-vcpkg-imgui-glfw.patch
        fix-cross-completions.patch
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        report ENABLE_SNT_REPORT
        server ENABLE_SNT_SERVER
        mcp ENABLE_SNT_MCP
        viewer ENABLE_SNT_VIEW
)

if("report" IN_LIST FEATURES)
    vcpkg_from_github(
        OUT_SOURCE_PATH BRIEFPP_SOURCE_PATH
        REPO vrtulka23/briefpp
        REF 624aa478149a0fa0e7213bb7cfb6d19615d6e771
        SHA512 1697cef47f04dd2105f0026ff36ee200ea86e450e38f58403d11f5eb213e82bba2b5b16d1d887599b518f0e1906a1cc56aebc6f76bb5cc7e150603b6a55476a1
    )
    set(SNT_BRIEFPP_OPTION -DSNT_BRIEFPP_INCLUDE_DIR=${BRIEFPP_SOURCE_PATH}/include)
endif()

if("server" IN_LIST FEATURES OR "mcp" IN_LIST FEATURES)
    set(SNT_HTTPLIB_OPTION -DSNT_HTTPLIB_INCLUDE_DIR=${CURRENT_INSTALLED_DIR}/include)
endif()

if("viewer" IN_LIST FEATURES AND NOT VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_OSX AND NOT VCPKG_TARGET_IS_IOS)
    vcpkg_find_acquire_program(PKGCONFIG)
    set(SNT_PKGCONFIG_OPTION "-DPKG_CONFIG_EXECUTABLE=${PKGCONFIG}")
endif()

vcpkg_find_acquire_program(PYTHON3)

vcpkg_cmake_configure(
    SOURCE_PATH ${SOURCE_PATH}
    OPTIONS
        -DENABLE_UNIT_TESTS=OFF
        -DENABLE_BINDING_PYTHON=OFF

        -DENABLE_CORE=ON
        -DENABLE_EXS=ON
        -DENABLE_VAL=ON
        -DENABLE_PUQ=ON
        -DENABLE_DIP=ON
        -DENABLE_MAT=ON
        -DENABLE_API=ON
        -DENABLE_BINDING_C=ON

        -DENABLE_EXEC_APPS=ON
        -DENABLE_EXEC_APPS_SNT=ON
        ${FEATURE_OPTIONS}
        -DENABLE_SNT_DMAP=OFF
        ${SNT_BRIEFPP_OPTION}
        -DENABLE_EXEC_EXAMPLES=OFF
        -DENABLE_EXEC_BENCHMARKS=OFF
    OPTIONS_RELEASE
        "-DPython3_EXECUTABLE=${PYTHON3}"
        ${SNT_PKGCONFIG_OPTION}
        ${SNT_HTTPLIB_OPTION}
    OPTIONS_DEBUG
        -DENABLE_EXEC_APPS=OFF
        -DENABLE_EXEC_APPS_SNT=OFF
        -DENABLE_SNT_SERVER=OFF
        -DENABLE_SNT_VIEW=OFF
        -DENABLE_SNT_DMAP=OFF
        -DENABLE_SNT_MCP=OFF
)

# Shell completion generation runs snt and needs its dependency DLLs.
vcpkg_cmake_install(ADD_BIN_TO_PATH)

vcpkg_copy_tools(TOOL_NAMES snt AUTO_CLEAN)

vcpkg_cmake_config_fixup(
    PACKAGE_NAME snt
    CONFIG_PATH lib/cmake/snt
)

# Headers should only be installed once.
file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

set(COPYRIGHT_FILES "${SOURCE_PATH}/LICENSE")
if("report" IN_LIST FEATURES)
    list(APPEND COPYRIGHT_FILES "${BRIEFPP_SOURCE_PATH}/LICENSE")
endif()

vcpkg_install_copyright(
    FILE_LIST ${COPYRIGHT_FILES}
    COMMENT "SciNumTools3 (and Brief++, when the report feature is enabled) are licensed under the MIT License. The MAT module also includes ionization energy data derived from NIST Standard Reference Database 78 (Atomic Spectra Database v5.12, https://dx.doi.org/10.18434/T4W30F), which is copyrighted by the U.S. Department of Commerce on behalf of the United States; see https://www.nist.gov/pml/atomic-spectra-database and https://www.nist.gov/open/license for terms."
)
