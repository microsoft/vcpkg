cmake_minimum_required(VERSION 3.18)

project(wxwidgets-example CXX)

option(FIND_PACKAGE_MODE CONFIG)
option(USE_WXRC "Use the wxrc resource compiler" ON)
set(PRINT_VARS "FIND_PACKAGE_MODE" CACHE STRING "Variables to print at the end of configuration")

find_package(wxWidgets "${FIND_PACKAGE_MODE}" REQUIRED)

add_executable(main WIN32 main.cpp)

if(FIND_PACKAGE_MODE STREQUAL "CONFIG")
    target_link_libraries(main PRIVATE wx::core wx::base)

    if(USE_WXRC)
        if(NOT TARGET wx::wxrc)
            message(FATAL_ERROR "No such target: wx::wxrc")
        endif()
        set(property IMPORTED_LOCATION)
        get_target_property(filepath wx::wxrc ${property})
        if(NOT filepath)
            get_target_property(configurations wx::wxrc IMPORTED_CONFIGURATIONS)
            list(POP_FRONT configurations config)
            set(property IMPORTED_LOCATION_${config})
            get_target_property(filepath wx::wxrc ${property})
        endif()
        execute_process(
            COMMAND "${filepath}" --help
            RESULTS_VARIABLE error_result
        )
        if(error_result)
            message(FATAL_ERROR "Failed to run wx::wxrc (${property}: ${filepath})")
        endif()
    endif()

else()
    target_compile_features(main PRIVATE cxx_std_11)
    target_compile_definitions(main PRIVATE ${wxWidgets_DEFINITIONS} "$<$<CONFIG:DEBUG>:${wxWidgets_DEFINITIONS_DEBUG}>")
    target_include_directories(main PRIVATE ${wxWidgets_INCLUDE_DIRS})
    target_link_libraries(main PRIVATE ${wxWidgets_LIBRARIES})

    if(USE_WXRC)
        execute_process(
            COMMAND "${wxWidgets_wxrc_EXECUTABLE}" --help
            RESULTS_VARIABLE error_result
        )
        if(error_result)
            message(FATAL_ERROR "Failed to run wxWidgets_wxrc_EXECUTABLE (${wxWidgets_wxrc_EXECUTABLE})")
        endif()
    endif()
endif()

foreach(var IN LISTS PRINT_VARS)
    message(STATUS "${var}:=${${var}}")
endforeach()
