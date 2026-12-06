set(openmind_libraries math logic extrapolator storage rt)
foreach(library IN LISTS openmind_libraries)
    if(MSVC)
        set_property(TARGET "${library}" PROPERTY MSVC_RUNTIME_LIBRARY "${CMAKE_MSVC_RUNTIME_LIBRARY}")
        get_target_property(compile_options "${library}" COMPILE_OPTIONS)
        list(REMOVE_ITEM compile_options "$<$<CONFIG:Release>:/MT>")
        set_property(TARGET "${library}" PROPERTY COMPILE_OPTIONS "${compile_options}")
    endif()
    install(FILES "$<TARGET_FILE:${library}>" DESTINATION lib
        RENAME "${CMAKE_STATIC_LIBRARY_PREFIX}openmind_${library}${CMAKE_STATIC_LIBRARY_SUFFIX}"
        COMPONENT openmind-sdk)
endforeach()

foreach(module IN ITEMS ct math logic extrapolator storage rt)
    install(DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/omnn/${module}"
        DESTINATION include/omnn COMPONENT openmind-sdk FILES_MATCHING
        PATTERN "*.h" PATTERN "*.hpp" PATTERN "*.inc" PATTERN "*.hxx"
        PATTERN "test" EXCLUDE PATTERN "tests" EXCLUDE PATTERN "3rdPartyTests" EXCLUDE)
endforeach()

configure_file("${CMAKE_CURRENT_LIST_DIR}/openmind-config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/openmind-config.cmake" @ONLY)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/openmind-config.cmake"
    DESTINATION share/openmind COMPONENT openmind-sdk)

add_custom_target(openmind-package
    COMMAND "${CMAKE_COMMAND}" --install "${CMAKE_BINARY_DIR}"
        --config "$<CONFIG>" --component openmind-sdk
    DEPENDS ${openmind_libraries}
    VERBATIM)
