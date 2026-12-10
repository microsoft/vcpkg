if(NOT DEFINED X_VCPKG_BUILD_GNU_LIBICONV)
    set(X_VCPKG_BUILD_GNU_LIBICONV 0)
    if(VCPKG_TARGET_IS_WINDOWS OR VCPKG_TARGET_IS_IOS OR VCPKG_TARGET_IS_BSD)
        set(X_VCPKG_BUILD_GNU_LIBICONV 1)
    elseif(VCPKG_TARGET_IS_ANDROID)
        vcpkg_cmake_get_vars(cmake_vars_file)
        include("${cmake_vars_file}")
        if(VCPKG_DETECTED_CMAKE_SYSTEM_VERSION VERSION_LESS "28")
            set(X_VCPKG_BUILD_GNU_LIBICONV 1)
        endif()
    endif()
endif()

if(NOT X_VCPKG_BUILD_GNU_LIBICONV)
    message(STATUS "Not building GNU libiconv.")
    set(VCPKG_POLICY_EMPTY_PACKAGE enabled)
    file(MAKE_DIRECTORY "${CURRENT_PACKAGES_DIR}/share/iconv")
    file(COPY "${CMAKE_CURRENT_LIST_DIR}/vcpkg-cmake-wrapper.cmake" DESTINATION "${CURRENT_PACKAGES_DIR}/share/iconv")
    return()
endif()

vcpkg_download_distfile(ARCHIVE
    URLS "https://ftpmirror.gnu.org/gnu/libiconv/libiconv-${VERSION}.tar.gz"
         "https://ftp.gnu.org/gnu/libiconv/libiconv-${VERSION}.tar.gz"
         "https://www.mirrorservice.org/sites/ftp.gnu.org/gnu/libiconv/libiconv-${VERSION}.tar.gz"
    FILENAME "libiconv-${VERSION}.tar.gz"
    SHA512 6e737df70a7f75791bb2425078488a2a630d9deb705821326e106b935114d750ba3cb14e294e29a76c306fb3b5424ae41f4adf63060674130e67bc01b12be531
)
vcpkg_extract_source_archive(SOURCE_PATH
    ARCHIVE "${ARCHIVE}"
    SOURCE_BASE "v${VERSION}"
    PATCHES
        0002-Config-for-MSVC.patch
        0003-Add-export.patch
)

# When targeting *some* MinGW toolchains, the quotes around the version string passed to windres
# on the command line get eaten by some level of shell interpolation which breaks the resource
# files, so we patch the version directly into the resource files ourselves.
vcpkg_replace_string("${SOURCE_PATH}/windows/iconv.rc" "PACKAGE_VERSION_STRING" "\"${VERSION}\"")
vcpkg_replace_string("${SOURCE_PATH}/windows/libiconv.rc" "PACKAGE_VERSION_STRING" "\"${VERSION}\"")

# cvtres is called without -machine and emits an x64 object for other targets.
vcpkg_replace_string("${SOURCE_PATH}/lib/Makefile.in" "cvtres -out:" "cvtres -machine:${VCPKG_TARGET_ARCHITECTURE} -out:")
vcpkg_replace_string("${SOURCE_PATH}/src/Makefile.in" "cvtres -out:" "cvtres -machine:${VCPKG_TARGET_ARCHITECTURE} -out:")

if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_MINGW AND CURRENT_INSTALLED_DIR MATCHES " ")
    vcpkg_replace_string("${SOURCE_PATH}/Makefile.in"
        "	cd install-tests && $(MAKE) all
"
        "	cd install-tests && $(MAKE) all

vcpkg-iconv:
	cd src && $(MAKE) vcpkg-iconv.exe
"
    )
    vcpkg_replace_string("${SOURCE_PATH}/src/Makefile.in"
        "# During \"make install\", we can build the final iconv executable.
"
        "vcpkg-iconv.exe : iconv.@OBJEXT@ ../lib/libiconv.la $(OBJECTS_RES_@WOE32@)
	$(LIBTOOL_LINK) $(CC) $(LDFLAGS) $(CFLAGS) $(iconv_LDFLAGS) iconv.@OBJEXT@ ../srclib/libicrt.a @LTLIBINTL@ ../lib/libiconv.la $(OBJECTS_RES_@WOE32@) -o iconv$(EXEEXT)

# During \"make install\", we can build the final iconv executable.
"
    )
endif()

vcpkg_list(SET OPTIONS)
if (NOT VCPKG_TARGET_IS_ANDROID)
    vcpkg_list(APPEND OPTIONS --enable-relocatable)
endif()

vcpkg_make_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        --enable-extra-encodings
        --without-libiconv-prefix
        --disable-nls
        ${OPTIONS}
)

if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_MINGW AND CURRENT_INSTALLED_DIR MATCHES " ")
    # GNU libtool cannot reliably install this project into a path containing spaces.
    vcpkg_make_install(TARGETS all vcpkg-iconv)

    foreach(config IN ITEMS RELEASE DEBUG)
        if(config STREQUAL "DEBUG" AND VCPKG_BUILD_TYPE)
            continue()
        endif()

        if(config STREQUAL "DEBUG")
            set(build_dir "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-dbg")
            set(package_dir "${CURRENT_PACKAGES_DIR}/debug")
            set(tool_dir "${CURRENT_PACKAGES_DIR}/tools/${PORT}/debug/bin")
        else()
            set(build_dir "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel")
            set(package_dir "${CURRENT_PACKAGES_DIR}")
            set(tool_dir "${CURRENT_PACKAGES_DIR}/tools/${PORT}/bin")
        endif()

        file(INSTALL
            "${build_dir}/lib/.libs/iconv.lib"
            "${build_dir}/libcharset/lib/.libs/charset.lib"
            DESTINATION "${package_dir}/lib"
        )
        if(VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
            set(iconv_exe "${build_dir}/src/.libs/iconv.exe")
        else()
            set(iconv_exe "${build_dir}/src/iconv.exe")
        endif()
        file(INSTALL "${iconv_exe}" DESTINATION "${tool_dir}")
        if(VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
            file(INSTALL
                "${build_dir}/lib/.libs/iconv-2.dll"
                "${build_dir}/libcharset/lib/.libs/charset-1.dll"
                DESTINATION "${package_dir}/bin"
            )
            file(INSTALL
                "${build_dir}/lib/.libs/iconv-2.dll"
                DESTINATION "${tool_dir}"
            )
        endif()
    endforeach()

    file(INSTALL
        "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel/include/iconv.h.inst"
        DESTINATION "${CURRENT_PACKAGES_DIR}/include"
        RENAME iconv.h
    )
    file(INSTALL
        "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel/libcharset/include/libcharset.h.inst"
        DESTINATION "${CURRENT_PACKAGES_DIR}/include"
        RENAME libcharset.h
    )
    file(INSTALL
        "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel/libcharset/include/localcharset.h.inst"
        DESTINATION "${CURRENT_PACKAGES_DIR}/include"
        RENAME localcharset.h
    )
else()
    vcpkg_make_install()
endif()

vcpkg_copy_pdbs()
vcpkg_copy_tool_dependencies("${CURRENT_PACKAGES_DIR}/tools/${PORT}/bin")
vcpkg_copy_tool_dependencies("${CURRENT_PACKAGES_DIR}/tools/${PORT}/debug/bin")

file(COPY "${CMAKE_CURRENT_LIST_DIR}/vcpkg-cmake-wrapper.cmake" DESTINATION "${CURRENT_PACKAGES_DIR}/share/iconv")

set(VCPKG_POLICY_ALLOW_RESTRICTED_HEADERS enabled)
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/share/${PORT}") # share contains unneeded doc files

# Please keep, the default usage is broken
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

# Handle copyright
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING.LIB" "${SOURCE_PATH}/COPYING" COMMENT "
The libiconv and libcharset libraries and their header files are under LGPL,
see COPYING.LIB below.

The iconv program and the documentation are under GPL, see COPYING below.")
