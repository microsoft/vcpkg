vcpkg_download_distfile(OPENVINOTOOLKIT_BACKPORT_40575_PATCH
    URLS https://github.com/openvinotoolkit/openvino/commit/f7e25ec2c7b06f5e3c1f38dc0a0cb51a9069da09.patch?full_index=1
    FILENAME openvinotoolkit-backport-40575.patch
    SHA512 c8904b074b8f6cdc1c7322cc7597e2a0c08a1779679ab99f3d9216f92e5eec505ac156fea9906e7f713f69ce9f7794767a9127f4ad3d0cff59c9bfa8c424dcff
)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO openvinotoolkit/openvino
    REF "${VERSION}"
    SHA512 2bc3948aef0f9368a003af90fd9be5dad2a47f874c7cdb256d3e67462220ca144743fcba5a88091e17ecb8d117a7ab30b34582645ab79db32ae7df5eb490e73d
    HEAD_REF master
    PATCHES
        # avoids massive debug object files
        msvc-debug-info-only-in-pdb.patch
        relax-protobuf-version.patch
        android-ignore-onetbb-warning.patch
        fix-onednn-include-order.patch
        "${OPENVINOTOOLKIT_BACKPORT_40575_PATCH}"
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        cpu             ENABLE_INTEL_CPU
        gpu             ENABLE_INTEL_GPU
        npu             ENABLE_INTEL_NPU
        auto            ENABLE_AUTO
        hetero          ENABLE_HETERO
        auto-batch      ENABLE_AUTO_BATCH
        ir              ENABLE_OV_IR_FRONTEND
        onnx            ENABLE_OV_ONNX_FRONTEND
        paddle          ENABLE_OV_PADDLE_FRONTEND
        pytorch         ENABLE_OV_PYTORCH_FRONTEND
        tensorflow      ENABLE_OV_TF_FRONTEND
        tensorflow-lite ENABLE_OV_TF_LITE_FRONTEND
)

if(ENABLE_INTEL_GPU)
    # python is required for conversion of OpenCL source files into .cpp.
    vcpkg_find_acquire_program(PYTHON3)

    # remove 'rapidjson' directory and use vcpkg's one to comply with ODR
    file(REMOVE_RECURSE "${SOURCE_PATH}/src/plugins/intel_gpu/thirdparty/rapidjson")

    vcpkg_from_github(
        OUT_SOURCE_PATH DEP_SOURCE_PATH
        REPO libxsmm/TernOCL
        REF 43ce83e1cdec77ecf83bf5680b1d4393d1b1e7e6
        SHA512 71f5db9209a9290bd4c5838b565178c690ded5e76e292e605b2de88e8bfb6916b1524cfda334afafd1882acb1aae3215d217f5e505b4b4dc342c455cc20ed45e
    )
    file(COPY "${DEP_SOURCE_PATH}/" DESTINATION "${SOURCE_PATH}/src/plugins/intel_gpu/thirdparty/TernOCL")

    vcpkg_from_github(
        OUT_SOURCE_PATH DEP_SOURCE_PATH
        REPO uxlfoundation/oneDNN
        REF ea401d0eac9f4b7abb2fc52a38eb59bc17fe6067
        SHA512 b13a14336170be6a7c10f6d98a242b5b5b7719760dac8ffc8438c55458a0ddc069af114fc6b9c848a5f6998e747dd8cc5115cfffe86b073d1c3f80875d6242dc
    )
    file(COPY "${DEP_SOURCE_PATH}/" DESTINATION "${SOURCE_PATH}/src/plugins/intel_gpu/thirdparty/onednn_gpu")

    list(APPEND FEATURE_OPTIONS
        "-DENABLE_SYSTEM_OPENCL=ON"
        "-DPython3_EXECUTABLE=${PYTHON3}"
        "-DTERNOCL_ROOT=${SOURCE_PATH}/src/plugins/intel_gpu/thirdparty/TernOCL"
    )
endif()

if(ENABLE_INTEL_CPU)
    vcpkg_from_github(
        OUT_SOURCE_PATH DEP_SOURCE_PATH
        REPO openvinotoolkit/oneDNN
        REF 12bc410b707814ea1e9082094cb2e930c9e6c319
        SHA512 96f6f16b86b49637204a51ec31c7f8ba81fd660d5b260caab04cac886b8cfb70a8ada754b189399d5db20b0b99874e5624d339a292f2cf960c773cc578d7b143
    )
    file(COPY "${DEP_SOURCE_PATH}/" DESTINATION "${SOURCE_PATH}/src/plugins/intel_cpu/thirdparty/onednn")

    vcpkg_from_github(
        OUT_SOURCE_PATH DEP_SOURCE_PATH
        REPO openvinotoolkit/mlas
        REF d1bc25ec4660cddd87804fcf03b2411b5dfb2e94
        SHA512 8d6dd319924135b7b22940d623305bf200b812ae64cde79000709de4fad429fbd43794301ef16e6f10ed7132777b7a73e9f30ecae7c030aea80d57d7c0ce4500
    )
    file(COPY "${DEP_SOURCE_PATH}/" DESTINATION "${SOURCE_PATH}/src/plugins/intel_cpu/thirdparty/mlas")

    if(VCPKG_TARGET_ARCHITECTURE MATCHES "arm")
        # scons (python tool) is required for ARM Compute Library building
        vcpkg_find_acquire_program(PYTHON3)

        x_vcpkg_get_python_packages(
            PYTHON_VERSION 3
            PYTHON_EXECUTABLE "${PYTHON3}"
            PACKAGES scons
            OUT_PYTHON_VAR OV_PYTHON_WITH_SCONS
        )

        list(APPEND FEATURE_OPTIONS "-DPython3_EXECUTABLE=${OV_PYTHON_WITH_SCONS}")

        vcpkg_from_github(
            OUT_SOURCE_PATH DEP_SOURCE_PATH
            REPO ARM-software/ComputeLibrary
            REF v53.3.1
            SHA512 61841e46681c776303e4396cbfe46ac69bb09792d832b799c0fba2bfb92182077fe764fa1c4af065a46649efc9a2f06c1fb66bb39ad370fc08153713b1074bbc
        )
        file(COPY "${DEP_SOURCE_PATH}/" DESTINATION "${SOURCE_PATH}/src/plugins/intel_cpu/thirdparty/ComputeLibrary")

        vcpkg_from_github(
            OUT_SOURCE_PATH DEP_SOURCE_PATH
            REPO ARM-software/kleidiai
            REF v1.26.0
            SHA512 bdb2fa30025d7cd885ab143df98f70c454e2ff7a5d94be6ac99cfa66dafa4a8dcd83f07652b285ef61ed8523bdb0d4c313b506cd1c71347d5400e935783fc459
        )
        file(COPY "${DEP_SOURCE_PATH}/" DESTINATION "${SOURCE_PATH}/src/plugins/intel_cpu/thirdparty/kleidiai")
    endif()
endif()

if(ENABLE_INTEL_GPU OR ENABLE_INTEL_NPU)
    list(APPEND FEATURE_OPTIONS "-DENABLE_SYSTEM_LEVEL_ZERO=ON")
endif()

if(ENABLE_INTEL_NPU)
    list(APPEND FEATURE_OPTIONS "-DENABLE_INTEL_NPU_INTERNAL=OFF")

    vcpkg_from_github(
        OUT_SOURCE_PATH DEP_SOURCE_PATH
        REPO intel/level-zero-npu-extensions
        REF b11dc98b48f9f0dbb8c3b44f73b42f295a32097f
        SHA512 ba8775eda7b4dd3ab9235cba79b168da360683cfb84adf3e073fd1eb8a68340a03d47f64a718f5a86b38d2da3603bb7923ea6038e37227eda99048f61bb1c9ae
    )
    file(COPY "${DEP_SOURCE_PATH}/" DESTINATION "${SOURCE_PATH}/src/plugins/intel_npu/thirdparty/level-zero-ext")

    if(VCPKG_TARGET_IS_WINDOWS AND VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
        vcpkg_download_distfile(
            NPU_PLUGIN_COMPILER_ARCHIVE
            URLS "https://storage.openvinotoolkit.org/dependencies/thirdparty/windows/npu_compiler/npu_compiler_vcl_windows_2026-8_5_0-a6ffbea.zip"
            FILENAME "npu_compiler_vcl_windows_2026-8_5_0-a6ffbea.zip"
            SHA512 92b1bb0cb750ec016cc563b7d6beea8cf84251d78a6418aa09089f06bcd0517b05a835bd39bef531a4e2b1974dc6d535583a9395f7639445227a5160b8d64096
        )
        vcpkg_extract_archive(
            ARCHIVE "${NPU_PLUGIN_COMPILER_ARCHIVE}"
            DESTINATION "${SOURCE_PATH}/npu_compiler"
        )
        list(APPEND FEATURE_OPTIONS "-DNPU_PLUGIN_COMPILER_ROOT=${SOURCE_PATH}/npu_compiler")
    endif()
endif()

if(ENABLE_OV_TF_FRONTEND OR ENABLE_OV_ONNX_FRONTEND OR ENABLE_OV_PADDLE_FRONTEND)
    list(APPEND FEATURE_OPTIONS "-DENABLE_SYSTEM_PROTOBUF=ON")
endif()

if(ENABLE_OV_TF_FRONTEND)
    list(APPEND FEATURE_OPTIONS "-DENABLE_SYSTEM_SNAPPY=ON")
endif()

if(ENABLE_OV_TF_LITE_FRONTEND OR ENABLE_INTEL_NPU)
    list(APPEND FEATURE_OPTIONS "-DENABLE_SYSTEM_FLATBUFFERS=ON")
endif()

if(CMAKE_HOST_WIN32)
    list(APPEND FEATURE_OPTIONS "-DENABLE_API_VALIDATOR=OFF")
endif()

if(VCPKG_TARGET_IS_WINDOWS)
    list(APPEND FEATURE_OPTIONS
        "-DENABLE_PDB_IN_RELEASE=ON"
        # Static CPU builds rename hundreds of oneDNN symbols, exceeding Windows' command-line limit.
        "-DCMAKE_NINJA_FORCE_RESPONSE_FILE=ON"
    )
endif()

vcpkg_find_acquire_program(PKGCONFIG)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        -DCMAKE_DISABLE_FIND_PACKAGE_OpenCV=ON
        -DCPACK_GENERATOR=VCPKG
        -DENABLE_CLANG_FORMAT=OFF
        -DENABLE_JS=OFF
        -DENABLE_NCC_STYLE=OFF
        -DENABLE_PYTHON=OFF
        -DENABLE_SAMPLES=OFF
        -DENABLE_SYSTEM_PUGIXML=ON
        -DENABLE_SYSTEM_TBB=ON
        -DENABLE_TBBBIND_2_5=OFF
        -DENABLE_TEMPLATE=OFF
        -DENABLE_PROFILING_ITT=OFF
        -DENABLE_OV_JAX_FRONTEND=OFF
        "-DPKG_CONFIG_EXECUTABLE=${PKGCONFIG}"
    MAYBE_UNUSED_VARIABLES
        CMAKE_NINJA_FORCE_RESPONSE_FILE # CMake complains about variables only used by generators
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup()

if(EXISTS "${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig/openvino.pc")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig/openvino.pc" "-ltbb" "-ltbb_debug")
endif()
vcpkg_fixup_pkgconfig()

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    vcpkg_replace_string(
        "${CURRENT_PACKAGES_DIR}/include/openvino/core/visibility.hpp"
        "#ifndef OPENVINO_EXTERN_C"
        "#ifndef OPENVINO_STATIC_LIBRARY\n#    define OPENVINO_STATIC_LIBRARY\n#endif\n\n#ifndef OPENVINO_EXTERN_C"
    )
    vcpkg_replace_string(
        "${CURRENT_PACKAGES_DIR}/include/openvino/c/ov_common.h"
        "#if defined(OPENVINO_STATIC_LIBRARY)"
        "#ifndef OPENVINO_STATIC_LIBRARY\n#    define OPENVINO_STATIC_LIBRARY\n#endif\n\n#if defined(OPENVINO_STATIC_LIBRARY)"
    )
endif()

if(ENABLE_INTEL_NPU AND VCPKG_TARGET_IS_WINDOWS AND VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
    file(GLOB_RECURSE openvino_built_dlls "${CURRENT_PACKAGES_DIR}/*.dll")
    list(FILTER openvino_built_dlls EXCLUDE REGEX "/openvino_intel_npu_(compiler|compiler_loader|vm_runtime)\\.dll$")
    vcpkg_copy_pdbs(BUILD_PATHS ${openvino_built_dlls})

    foreach(config IN ITEMS "" "debug/")
        file(INSTALL
            "${SOURCE_PATH}/npu_compiler/pdb/openvino_intel_npu_compiler.pdb"
            "${SOURCE_PATH}/npu_compiler/pdb/openvino_intel_npu_compiler_loader.pdb"
            "${SOURCE_PATH}/npu_compiler/pdb/openvino_intel_npu_vm_runtime.pdb"
            DESTINATION "${CURRENT_PACKAGES_DIR}/${config}bin"
        )
    endforeach()
else()
    vcpkg_copy_pdbs()
endif()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/debug/include"
)

set(OPENVINO_EXTRA_COPYRIGHT_FILES)
if(ENABLE_INTEL_GPU)
    list(APPEND OPENVINO_EXTRA_COPYRIGHT_FILES
        "${SOURCE_PATH}/src/plugins/intel_gpu/thirdparty/TernOCL/LICENSE.md"
        "${SOURCE_PATH}/src/plugins/intel_gpu/thirdparty/TernOCL/NOTICE"
    )
endif()

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
        "${SOURCE_PATH}/licensing/third-party-programs.txt"
        "${SOURCE_PATH}/licensing/onednn_third-party-programs.txt"
        "${SOURCE_PATH}/licensing/runtime-third-party-programs.txt"
         ${OPENVINO_EXTRA_COPYRIGHT_FILES}
    COMMENT
        "OpenVINO License")

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
