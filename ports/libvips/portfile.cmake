vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO libvips/libvips
    REF v${VERSION}
    SHA512 ac61a848a67c2c77bbc97c4d460441500cc3d8970a2e97cadc8881393a1db6a0567dd4e285fdecdeabb46ea0fcf3556f0a653aba8f296e12b549b95a0ef12600
    HEAD_REF master
)

vcpkg_add_to_path("${CURRENT_HOST_INSTALLED_DIR}/tools/glib/")

# Derive Meson feature/boolean options directly from upstream meson_options.txt
# so we can disable any default features, as vcpkg is opt-in as default.
file(STRINGS "${SOURCE_PATH}/meson_options.txt" _meson_option_lines)

set(MESON_FEATURE_OPTIONS)
set(MESON_BOOLEAN_OPTIONS)
set(_current_option_name "")
set(_current_option_type "")

foreach(_line IN LISTS _meson_option_lines)
    string(STRIP "${_line}" _line)

    if(_line MATCHES "^option\\('([^']+)'")
        set(_current_option_name "${CMAKE_MATCH_1}")
        set(_current_option_type "")
    elseif(NOT _current_option_name STREQUAL "" AND _line MATCHES "^type:[ ]*'([^']+)'")
        set(_current_option_type "${CMAKE_MATCH_1}")

        if(_current_option_type STREQUAL "feature")
            list(APPEND MESON_FEATURE_OPTIONS "${_current_option_name}")
        elseif(_current_option_type STREQUAL "boolean")
            list(APPEND MESON_BOOLEAN_OPTIONS "${_current_option_name}")
        endif()
    elseif(NOT _current_option_name STREQUAL "" AND _line STREQUAL ")")
        set(_current_option_name "")
        set(_current_option_type "")
    endif()
endforeach()

if(MESON_FEATURE_OPTIONS STREQUAL "" AND MESON_BOOLEAN_OPTIONS STREQUAL "")
    message(FATAL_ERROR "Failed to parse Meson feature options from ${SOURCE_PATH}/meson_options.txt")
endif()

set(OPTIONS)
foreach(meson_option IN LISTS MESON_FEATURE_OPTIONS)
    if("${meson_option}" IN_LIST FEATURES)
        list(APPEND OPTIONS -D${meson_option}=enabled)
    else()
        list(APPEND OPTIONS -D${meson_option}=disabled)
    endif()
endforeach()

foreach(boolean_option IN LISTS MESON_BOOLEAN_OPTIONS)
    if("${boolean_option}" IN_LIST FEATURES)
        list(APPEND OPTIONS -D${boolean_option}=true)
    else()
        list(APPEND OPTIONS -D${boolean_option}=false)
    endif()
endforeach()

vcpkg_configure_meson(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS ${OPTIONS}
)

vcpkg_install_meson()
vcpkg_copy_pdbs()
vcpkg_fixup_pkgconfig()

if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/lib/pkgconfig/vips.pc" " -DHAVE_CONFIG_H" "")
    if(NOT VCPKG_BUILD_TYPE)
        vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig/vips.pc" " -DHAVE_CONFIG_H" "")
    endif()
    if("cplusplus" IN_LIST FEATURES)
        vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/lib/pkgconfig/vips-cpp.pc" " -DHAVE_CONFIG_H" "")
        if(NOT VCPKG_BUILD_TYPE)
            vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/debug/lib/pkgconfig/vips-cpp.pc" " -DHAVE_CONFIG_H" "")
        endif()
    endif()
endif()

if("tools" IN_LIST FEATURES)
    vcpkg_copy_tools(
        TOOL_NAMES
            vips
            vipsedit
            vipsheader
            vipsthumbnail
        AUTO_CLEAN
    )
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
