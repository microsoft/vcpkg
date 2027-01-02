set(VCPKG_POLICY_MISMATCHED_NUMBER_OF_BINARIES enabled)
vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)

vcpkg_download_distfile(ARCHIVE
    URLS "https://openfec.inrialpes.fr/files/openfec_v1_4_2.tgz"
    FILENAME "openfec_v1_4_2.tgz"
    SHA512 e7e32c2157929a89e5cd3132b7cd042657363edee4dfe053755837b6f88e4078c257e18b83f01685cc9b4a03899efdc36a43be27e29b6d56640aeec49ac8bce1
)

vcpkg_extract_source_archive(
    SOURCE_PATH
    ARCHIVE ${ARCHIVE}
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5
    OPTIONS_DEBUG
        -DDEBUG=ON
)
vcpkg_cmake_build()

if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "release")
    file(GLOB OPENFEC_RELEASE_LIBS "${SOURCE_PATH}/bin/Release/*openfec*")
    file(COPY ${OPENFEC_RELEASE_LIBS} DESTINATION "${CURRENT_PACKAGES_DIR}/lib")
endif()
if(NOT VCPKG_BUILD_TYPE OR VCPKG_BUILD_TYPE STREQUAL "debug")
    file(GLOB OPENFEC_DEBUG_LIBS "${SOURCE_PATH}/bin/Debug/*openfec*")
    file(COPY ${OPENFEC_DEBUG_LIBS} DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib")
endif()

file(COPY "${SOURCE_PATH}/src/" DESTINATION "${CURRENT_PACKAGES_DIR}/include")
file(GLOB_RECURSE OPENFEC_SOURCE_FILES "${CURRENT_PACKAGES_DIR}/include/*.c" "${CURRENT_PACKAGES_DIR}/include/CMakeLists.txt")
file(REMOVE ${OPENFEC_SOURCE_FILES})
file(GLOB_RECURSE OPENFEC_METADATA_FILES "${CURRENT_PACKAGES_DIR}/include/*/.DS_Store" "${CURRENT_PACKAGES_DIR}/include/*/._*")
file(REMOVE ${OPENFEC_METADATA_FILES})

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENCE_CeCILL-C_V1-en.txt"
    "${SOURCE_PATH}/Licence_CeCILL_V2-en.txt"
    "${CMAKE_CURRENT_LIST_DIR}/NOTICE-Radford-Neal.txt"
    "${CMAKE_CURRENT_LIST_DIR}/NOTICE-CeCILL-V2.txt"
)
