# Set VCPKG_POLICY_DLLS_IN_STATIC_LIBRARY instead of using `vcpkg_check_linkage` because
# these DLLs don't link with a CRT.
set(VCPKG_POLICY_DLLS_IN_STATIC_LIBRARY enabled)
set(VCPKG_POLICY_ALLOW_EXES_IN_BIN enabled)

set(_installNuGet ON)

if(VCPKG_TARGET_IS_XBOX)

    cmake_path(SET GameDKXboxLatest "$ENV{GameDKXboxLatest}")
    cmake_path(SET GRDKLatest "$ENV{GRDKLatest}")
    cmake_path(SET GXDKLatest "$ENV{GXDKLatest}")

    find_file(GAMEINPUT_H
      NAMES GameInput.h
      PATHS "${GameDKXboxLatest}/xbox/include"
            "${GRDKLatest}/gameKit/Include"
            "${GXDKLatest}/gameKit/Include"
      NO_DEFAULT_PATH
    )

    find_library(GAMEINPUT_LIB
      NAMES GameInput.lib
      PATHS "${GameDKXboxLatest}/xbox/lib/x64"
            "${GRDKLatest}/gameKit/Lib/amd64"
            "${GXDKLatest}/gameKit/Lib/amd64"
      NO_DEFAULT_PATH
    )

    if(NOT (GAMEINPUT_H AND GAMEINPUT_LIB))
        message(FATAL_ERROR "Ensure you have installed the Microsoft GDK with Xbox Extensions installed. See https://aka.ms/gdkx.")
    endif()

    # Output user-friendly status message for installed edition.
    if(${GAMEINPUT_H} MATCHES ".*/([0-9][0-9])([0-9][0-9])([0-9][0-9])/.*")
        set(GDKEditionNumber ${CMAKE_MATCH_1}${CMAKE_MATCH_2}${CMAKE_MATCH_3})
        set(_months "null" "January" "February" "March" "April" "May" "June" "July" "August" "September" "October" "November" "December")
        list(GET _months ${CMAKE_MATCH_2} month)
        set(update "")
        if(${CMAKE_MATCH_3} GREATER 0)
            set(update " Update ${CMAKE_MATCH_3}")
        endif()
        message(STATUS "Found the Microsoft GDK with Xbox Extensions (${month} 20${CMAKE_MATCH_1}${update})")
    else()
        set(GDKEditionNumber 000000)
    endif()

    if(GDKEditionNumber LESS 251000)
        # GameInput NuGet package works on Xbox, but only for October 2025 or later.
        message(STATUS "Using GameInput files from the installed GDKX")
        set(_installNuGet OFF)
        set(LIB_NAME "gameinput.lib")

        file(INSTALL ${GAMEINPUT_H} DESTINATION "${CURRENT_PACKAGES_DIR}/include")
        file(INSTALL ${GAMEINPUT_LIB} DESTINATION "${CURRENT_PACKAGES_DIR}/lib")

        if(NOT VCPKG_BUILD_TYPE)
            file(INSTALL ${GAMEINPUT_LIB} DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib")
        endif()

        set(VCPKG_POLICY_SKIP_COPYRIGHT_CHECK enabled)
    endif()

endif()

if(_installNuGet)

    vcpkg_download_distfile(ARCHIVE
        URLS "https://www.nuget.org/api/v2/package/Microsoft.GameInput/${VERSION}"
        FILENAME "gameinput.${VERSION}.zip"
        SHA512 f2865d53418bc4135180370d3439b063c166186b9479b150413bbafe7daffbb77f8c7ee3fffc8fa4b73161b0729c8f4bfcde5967490167a93ce60f010be6104c
    )

    vcpkg_extract_source_archive(
        PACKAGE_PATH
        ARCHIVE ${ARCHIVE}
        NO_REMOVE_ONE_LEVEL
    )

    file(INSTALL "${PACKAGE_PATH}/native/include/gameinput.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

    set(REDIST_BINS "${PACKAGE_PATH}/native/bin/${VCPKG_TARGET_ARCHITECTURE}/GameInputRedist.dll")
    if(NOT VCPKG_TARGET_IS_XBOX)
        file(INSTALL "${PACKAGE_PATH}/redist/GameInputRedist.msi" DESTINATION "${CURRENT_PACKAGES_DIR}/tools")

        list(APPEND REDIST_BINS "${PACKAGE_PATH}/native/bin/${VCPKG_TARGET_ARCHITECTURE}/GameInputRawInputProxy.exe")
    endif()

    file(INSTALL ${REDIST_BINS} DESTINATION "${CURRENT_PACKAGES_DIR}/bin")
    if(NOT VCPKG_BUILD_TYPE)
        file(INSTALL ${REDIST_BINS} DESTINATION "${CURRENT_PACKAGES_DIR}/debug/bin")
    endif()

    vcpkg_install_copyright(FILE_LIST "${PACKAGE_PATH}/LICENSE.txt" "${PACKAGE_PATH}/NOTICE.txt")

    if(VCPKG_TARGET_IS_MINGW)
        # "Thick" GameInput.lib is not compatible with MinGW

        file(COPY "${PACKAGE_PATH}/native/src/GameInput.cpp" DESTINATION "${CURRENT_BUILDTREES_DIR}/fixlib")

        configure_file("${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt.in"
            "${CURRENT_BUILDTREES_DIR}/fixlib/CMakeLists.txt"
            COPYONLY)

        vcpkg_cmake_configure(SOURCE_PATH "${CURRENT_BUILDTREES_DIR}/fixlib")

        vcpkg_cmake_install()

        set(LIB_NAME "libGameInput.a")
    else()
        file(INSTALL "${PACKAGE_PATH}/native/lib/${VCPKG_TARGET_ARCHITECTURE}/gameinput.lib" DESTINATION "${CURRENT_PACKAGES_DIR}/lib")

        if(NOT VCPKG_BUILD_TYPE)
            file(INSTALL "${PACKAGE_PATH}/native/lib/${VCPKG_TARGET_ARCHITECTURE}/gameinput.lib" DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib")
        endif()

        set(LIB_NAME "gameinput.lib")
    endif()

endif()

configure_file("${CMAKE_CURRENT_LIST_DIR}/gameinput-config.cmake.in"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/${PORT}-config.cmake"
    @ONLY)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
