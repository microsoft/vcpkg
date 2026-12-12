get_filename_component(_mp3lame_root "${CMAKE_CURRENT_LIST_DIR}" PATH)
get_filename_component(_mp3lame_root "${_mp3lame_root}" PATH)

if(NOT TARGET mp3lame::mp3lame)
    set(_mp3lame_lib_names libmp3lame libmp3lame-static mp3lame)
    find_library(_mp3lame_rel_lib NAMES ${_mp3lame_lib_names} PATHS "${_mp3lame_root}/lib" NO_CACHE NO_DEFAULT_PATH)
    find_library(_mp3lame_dbg_lib NAMES ${_mp3lame_lib_names} PATHS "${_mp3lame_root}/debug/lib" NO_CACHE NO_DEFAULT_PATH)

    add_library(mp3lame::mp3lame UNKNOWN IMPORTED)
    set_target_properties(mp3lame::mp3lame PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${_mp3lame_root}/include"
        IMPORTED_CONFIGURATIONS RELEASE
        IMPORTED_LOCATION_RELEASE "${_mp3lame_rel_lib}"
    )
    if(_mp3lame_dbg_lib)
        set_target_properties(mp3lame::mp3lame PROPERTIES IMPORTED_LOCATION_DEBUG "${_mp3lame_dbg_lib}")
        set_property(TARGET mp3lame::mp3lame APPEND PROPERTY IMPORTED_CONFIGURATIONS DEBUG)
    endif()
    unset(_mp3lame_rel_lib)
    unset(_mp3lame_dbg_lib)
    unset(_mp3lame_lib_names)

    if(EXISTS "${_mp3lame_root}/include/mpg123.h")
        find_library(_mpg123_rel_lib NAMES mpg123
            PATHS "${_mp3lame_root}/lib" NO_CACHE NO_DEFAULT_PATH)
        find_library(_mpg123_dbg_lib NAMES mpg123
            PATHS "${_mp3lame_root}/debug/lib" NO_CACHE NO_DEFAULT_PATH)
        if(NOT _mpg123_rel_lib)
            message(FATAL_ERROR "mpg123 is required by the mp3lame decoder feature, but its library was not found")
        endif()

        if(_mpg123_dbg_lib)
            set(_mpg123_link_libs
                "$<$<CONFIG:Debug>:${_mpg123_dbg_lib}>;$<$<NOT:$<CONFIG:Debug>>:${_mpg123_rel_lib}>")
        else()
            set(_mpg123_link_libs "${_mpg123_rel_lib}")
        endif()
        set_property(TARGET mp3lame::mp3lame APPEND PROPERTY
            INTERFACE_LINK_LIBRARIES "${_mpg123_link_libs}")
        unset(_mpg123_link_libs)
    endif()
endif()

unset(_mp3lame_root)
