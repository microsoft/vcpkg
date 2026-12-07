if(NOT TARGET unofficial::cycfi-infra::cycfi-infra)
    add_library(unofficial::cycfi-infra::cycfi-infra INTERFACE IMPORTED)
    set_target_properties(unofficial::cycfi-infra::cycfi-infra PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${CMAKE_CURRENT_LIST_DIR}/../../include"
        INTERFACE_COMPILE_FEATURES cxx_std_20
    )
endif()
