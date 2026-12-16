include(CMakeFindDependencyMacro)
find_dependency(unofficial-cycfi-infra CONFIG REQUIRED)

if(NOT TARGET unofficial::cycfi-q::libq)
    add_library(unofficial::cycfi-q::libq INTERFACE IMPORTED)
    set_target_properties(unofficial::cycfi-q::libq PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${CMAKE_CURRENT_LIST_DIR}/../../include"
        INTERFACE_COMPILE_FEATURES cxx_std_20
        INTERFACE_LINK_LIBRARIES unofficial::cycfi-infra::cycfi-infra
    )
endif()
