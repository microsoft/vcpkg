vcpkg_from_sourceforge(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO lame/lame
    REF "${VERSION}"
    FILENAME "lame-${VERSION}.tar.gz"
    SHA512 d3d68a081c3ae4111b65d46b82568a4a51cd955319de2d0a8056e578bc4fc27c4ca5812d50098d4102e310d8e64ad8d96d0a79d296675419dbdc12de49e3b9ce
    PATCHES
        00001-msvc-upgrade-solution-up-to-vc11.patch
        add-macos-universal-config.patch
)

if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_MINGW)
    if(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm64")
        set(platform "ARM64")
        set(machine "ARM64")
    elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm")
        set(platform "ARM")
        set(machine "ARM")
    elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "x64")
        set(platform "x64")
        set(machine "x64")
    else()
        set(platform "Win32")
        set(machine "x86")
    endif()

    file(READ "${SOURCE_PATH}/vc_solution/vc11_lame.sln" sln_con)
    string(REPLACE "|Win32" "|${platform}" sln_con "${sln_con}")
    string(REPLACE "\"vc11_" "\"${machine}_vc11_" sln_con "${sln_con}")
    file(WRITE "${SOURCE_PATH}/vc_solution/${machine}_vc11_lame.sln" "${sln_con}")

    file(GLOB vcxprojs RELATIVE "${SOURCE_PATH}/vc_solution" "${SOURCE_PATH}/vc_solution/vc11_*.vcxproj")
    foreach(vcxproj ${vcxprojs})
        file(READ "${SOURCE_PATH}/vc_solution/${vcxproj}" vcxproj_con)

        if(NOT VCPKG_CRT_LINKAGE STREQUAL "dynamic")
            string(REPLACE "DLL</RuntimeLibrary>" "</RuntimeLibrary>" vcxproj_con "${vcxproj_con}")
        endif()

        string(REPLACE "/machine:x86" "/machine:${machine}" vcxproj_con "${vcxproj_con}")
        string(REPLACE "<Platform>Win32</Platform>" "<Platform>${platform}</Platform>" vcxproj_con "${vcxproj_con}")
        string(REPLACE "|Win32" "|${platform}" vcxproj_con "${vcxproj_con}")
        string(REPLACE "Include=\"vc11_" "Include=\"${machine}_vc11_" vcxproj_con "${vcxproj_con}")

        if(NOT VCPKG_TARGET_IS_UWP)
            string(REPLACE "/APPCONTAINER" "" vcxproj_con "${vcxproj_con}")
        endif()

        file(WRITE "${SOURCE_PATH}/vc_solution/${machine}_${vcxproj}" "${vcxproj_con}")
    endforeach()

    if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
        set(msbuild_target "libmp3lame-static")
    else()
        set(msbuild_target "libmp3lame")
    endif()

    if("frontend" IN_LIST FEATURES)
        string(APPEND msbuild_target "\\;lame")
    endif()

    vcpkg_list(SET msbuild_decoder_options)
    if("decoder" IN_LIST FEATURES)
        set(props_file "${SOURCE_PATH}/vc_solution/vc11_lame_config.props")
        file(READ "${props_file}" props_content)
        string(REPLACE
            "<PreprocessorDefinitions>"
            "<PreprocessorDefinitions>HAVE_MPG123;"
            props_content
            "${props_content}"
        )
        file(WRITE "${props_file}" "${props_content}")
        vcpkg_list(APPEND msbuild_decoder_options
            DEPENDENT_PKGCONFIG libmpg123
        )
    endif()

    vcpkg_msbuild_install(
        SOURCE_PATH "${SOURCE_PATH}"
        PROJECT_SUBPATH "vc_solution/${machine}_vc11_lame.sln"
        TARGET "${msbuild_target}"
        PLATFORM "${platform}"
        ${msbuild_decoder_options}
    )

    file(COPY "${SOURCE_PATH}/include/lame.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include/lame")

    if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
        file(REMOVE_RECURSE
            "${CURRENT_PACKAGES_DIR}/bin"
            "${CURRENT_PACKAGES_DIR}/lib/libmp3lame.lib"
            "${CURRENT_PACKAGES_DIR}/debug/bin"
            "${CURRENT_PACKAGES_DIR}/debug/lib/libmp3lame.lib"
        )
    else()
        file(REMOVE
            "${CURRENT_PACKAGES_DIR}/lib/libmp3lame-static.lib"
            "${CURRENT_PACKAGES_DIR}/debug/lib/libmp3lame-static.lib"
        )
    endif()
else()
    vcpkg_list(SET OPTIONS)
    if("decoder" IN_LIST FEATURES)
        list(APPEND OPTIONS --enable-decoder)
    else()
        list(APPEND OPTIONS --disable-decoder)
    endif()
    if("frontend" IN_LIST FEATURES)
        list(APPEND OPTIONS --enable-frontend)
    else()
        list(APPEND OPTIONS --disable-frontend)
    endif()

    if(NOT VCPKG_TARGET_IS_MINGW)
        list(APPEND OPTIONS --with-pic=yes)
    endif()

    vcpkg_make_configure(
        SOURCE_PATH "${SOURCE_PATH}"
        OPTIONS
            ${OPTIONS}
    )
    vcpkg_make_install()
    vcpkg_fixup_pkgconfig()
    if("decoder" IN_LIST FEATURES)
        file(GLOB pc_files
            "${CURRENT_PACKAGES_DIR}/lib/pkgconfig/lame.pc"
            "${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig/lame.pc"
        )
        foreach(pc_file IN LISTS pc_files)
            file(READ "${pc_file}" pc_content)
            if(NOT pc_content MATCHES "Requires\\.private:[^\n]*libmpg123")
                file(APPEND "${pc_file}" "\nRequires.private: libmpg123\n")
            endif()
        endforeach()
        unset(pc_content)
        unset(pc_files)
    endif()

    file(REMOVE_RECURSE
        "${CURRENT_PACKAGES_DIR}/debug/include"
        "${CURRENT_PACKAGES_DIR}/debug/share"
        "${CURRENT_PACKAGES_DIR}/share/${PORT}/doc"
        "${CURRENT_PACKAGES_DIR}/share/${PORT}/man1"
    )
endif()

# unofficial, but port legacy
set(MP3LAME_HAS_DECODER OFF)
if("decoder" IN_LIST FEATURES)
    set(MP3LAME_HAS_DECODER ON)
endif()
configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/mp3lame-config.cmake"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/mp3lame-config.cmake"
    @ONLY
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
