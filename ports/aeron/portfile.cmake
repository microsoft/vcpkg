vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO aeron-io/aeron
    REF "${VERSION}"
    SHA512 519709e63ad6d66023fff39dfd7067dc4d9cbb74ae6e631d3f3b665cbb603e46942e2bbfba95407dac5e8f2ee8599542826c4ce545da72eb0cbab2c5e2a8a2bb
    HEAD_REF master
    PATCHES
        patches/add-libuuid-vcpkg-support.patch
        patches/fix-static-crt-linkage.patch
        patches/fix-library-linkage.patch
        patches/fix-atomic-operations.patch
        patches/fix-platform-detection.patch
        patches/enable-x86-large-address-aware.patch
)

# Set archive option based on feature
if("archive" IN_LIST FEATURES)
    set(BUILD_ARCHIVE ON)
else()
    set(BUILD_ARCHIVE OFF)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DAERON_INSTALL_TARGETS=ON
        -DAERON_TESTS=OFF
        -DAERON_BUILD_DOCUMENTATION=OFF
        -DAERON_BUILD_SAMPLES=OFF
        -DBUILD_AERON_ARCHIVE_API=${BUILD_ARCHIVE}
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/aeron)

# Aeron installs DLLs into lib; move them to bin and update the exported targets.
if(NOT VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    file(MAKE_DIRECTORY "${CURRENT_PACKAGES_DIR}/bin" "${CURRENT_PACKAGES_DIR}/debug/bin")
    file(GLOB RELEASE_DLLS "${CURRENT_PACKAGES_DIR}/lib/*.dll")
    file(GLOB DEBUG_DLLS "${CURRENT_PACKAGES_DIR}/debug/lib/*.dll")
    if(RELEASE_DLLS)
        file(COPY ${RELEASE_DLLS} DESTINATION "${CURRENT_PACKAGES_DIR}/bin")
        file(REMOVE ${RELEASE_DLLS})
    endif()
    if(DEBUG_DLLS)
        file(COPY ${DEBUG_DLLS} DESTINATION "${CURRENT_PACKAGES_DIR}/debug/bin")
        file(REMOVE ${DEBUG_DLLS})
    endif()

    # The exported CMake targets still point at lib after the DLL relocation.
    file(GLOB_RECURSE AERON_CMAKE_EXPORTS "${CURRENT_PACKAGES_DIR}/share/${PORT}/*.cmake")
    foreach(cmake_file IN LISTS AERON_CMAKE_EXPORTS)
        file(READ "${cmake_file}" cmake_contents)
        foreach(dll IN LISTS RELEASE_DLLS DEBUG_DLLS)
            get_filename_component(dll_name "${dll}" NAME)
            string(REPLACE "/lib/${dll_name}" "/bin/${dll_name}" cmake_contents "${cmake_contents}")
        endforeach()
        file(WRITE "${cmake_file}" "${cmake_contents}")
    endforeach()
endif()

# Copy aeronmd tools
vcpkg_copy_tools(TOOL_NAMES aeronmd aeronmd_s AUTO_CLEAN)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
