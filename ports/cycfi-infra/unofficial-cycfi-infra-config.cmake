if(NOT TARGET unofficial::cycfi-infra::cycfi-infra)
    add_library(unofficial::cycfi-infra::cycfi-infra INTERFACE IMPORTED)
    set_target_properties(unofficial::cycfi-infra::cycfi-infra PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${CMAKE_CURRENT_LIST_DIR}/../../include"
        INTERFACE_COMPILE_FEATURES cxx_std_20
    )
    if(MSVC)
        set_property(TARGET unofficial::cycfi-infra::cycfi-infra
            APPEND PROPERTY INTERFACE_COMPILE_OPTIONS /Zc:__cplusplus)
    endif()
endif()
