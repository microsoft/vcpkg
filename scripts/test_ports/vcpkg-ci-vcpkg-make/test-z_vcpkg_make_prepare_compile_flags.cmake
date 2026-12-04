cmake_minimum_required(VERSION 3.25)

include("${CMAKE_CURRENT_LIST_DIR}/../unit-test-cmake/test-macros.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/../../cmake/z_vcpkg_function_arguments.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/../../cmake/vcpkg_list.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/../../cmake/vcpkg_host_path_list.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/../../cmake/vcpkg_backup_restore_env_vars.cmake")
include("${CURRENT_HOST_INSTALLED_DIR}/share/vcpkg-make/vcpkg_scripts.cmake")
include("${CURRENT_HOST_INSTALLED_DIR}/share/vcpkg-make/vcpkg_make.cmake")

if(CMAKE_HOST_WIN32)
    set(VCPKG_HOST_PATH_SEPARATOR ";")
else()
    set(VCPKG_HOST_PATH_SEPARATOR ":")
endif()

set(VCPKG_COMBINED_C_FLAGS_Release "-O2 -DNDEBUG")
set(VCPKG_COMBINED_CXX_FLAGS_Release "-O2 -DNDEBUG")
set(VCPKG_COMBINED_C_FLAGS_Debug "-g -O0 -DDEBUG")
set(VCPKG_COMBINED_CXX_FLAGS_Debug "-g -O0 -DDEBUG")
set(VCPKG_COMBINED_SHARED_LINKER_FLAGS_Release "-L/mylibpath")
set(VCPKG_COMBINED_SHARED_LINKER_FLAGS_Debug "-L/debuglibpath")
set(CURRENT_INSTALLED_DIR "C:/vcpkg_installed/x64-windows")

# Test Case: Release Flag Generation
set(flags_out)
z_vcpkg_make_prepare_compile_flags(
    COMPILER_FRONTEND "MSVC"
    CONFIG "Release"
    FLAGS_OUT flags_out
    LANGUAGES "C" "CXX"
)

set(expected_cflags "-Xcompiler -O2 -Xcompiler -DNDEBUG")
set(expected_cxxflags "-Xcompiler -O2 -Xcompiler -DNDEBUG")
set(expected_ldflags "-Xlinker -Xlinker -Xlinker -L/mylibpath")

unit_test_check_variable_equal([[]] CFLAGS_Release "${expected_cflags}")
unit_test_check_variable_equal([[]] CXXFLAGS_Release "${expected_cxxflags}")
unit_test_check_variable_equal([[]] LDFLAGS_Release "${expected_ldflags}")


# Test Case: Debug flag generation
set(flags_out)
z_vcpkg_make_prepare_compile_flags(
    COMPILER_FRONTEND "MSVC"
    CONFIG "Debug"
    FLAGS_OUT flags_out
    LANGUAGES "C" "CXX"
)

# Expected Debug flags
set(expected_cflags "-Xcompiler -g -Xcompiler -O0 -Xcompiler -DDEBUG")
set(expected_cxxflags "-Xcompiler -g -Xcompiler -O0 -Xcompiler -DDEBUG")
set(expected_ldflags "-Xlinker -Xlinker -Xlinker -L/debuglibpath")

# Check the values of the Debug flags
unit_test_check_variable_equal([[]] CFLAGS_Debug "${expected_cflags}")
unit_test_check_variable_equal([[]] CXXFLAGS_Debug "${expected_cxxflags}")
unit_test_check_variable_equal([[]] LDFLAGS_Debug "${expected_ldflags}")

# Test Case: NO_FLAG_ESCAPING (MSVC, Debug)
set(flags_out)
unset(CFLAGS_Debug)
unset(CXXFLAGS_Debug)
unset(LDFLAGS_Debug)
z_vcpkg_make_prepare_compile_flags(
    NO_FLAG_ESCAPING
    COMPILER_FRONTEND "MSVC"
    CONFIG "Debug"
    FLAGS_OUT flags_out
    LANGUAGES "C" "CXX"
)

set(expected_cflags "-g -O0 -DDEBUG")
set(expected_cxxflags "-g -O0 -DDEBUG")
set(expected_ldflags "-L/debuglibpath")

unit_test_check_variable_equal([[]] CFLAGS_Debug "${expected_cflags}")
unit_test_check_variable_equal([[]] CXXFLAGS_Debug "${expected_cxxflags}")
unit_test_check_variable_equal([[]] LDFLAGS_Debug "${expected_ldflags}")

# Test Case: Different Languages and Compiler Frontend (GCC)
set(flags_out)
z_vcpkg_make_prepare_compile_flags(
    COMPILER_FRONTEND "GCC"
    CONFIG "Release"
    FLAGS_OUT flags_out
    LANGUAGES "C" "CXX" "ASM"
)

unit_test_check_variable_unset([[]] "${ASMFLAGS_Release}")
set(expected_gcc_cflags "-O2 -DNDEBUG")
unit_test_check_variable_equal([[]] expected_gcc_cflags "${CFLAGS_Release}")

# Test Case: No Languages Defined (Should Default to C;CXX)
set(flags_out)
unset(CFLAGS_Release)
unset(CXXFLAGS_Release)
unset(LDFLAGS_Release)
unset(ASMFLAGS_Release)
z_vcpkg_make_prepare_compile_flags(
    COMPILER_FRONTEND "MSVC"
    CONFIG "Release"
    FLAGS_OUT flags_out
)

# Verify that both CFLAGS and CXXFLAGS are set since they should default to C and C++
if(NOT CFLAGS_Release)
    message(FATAL_ERROR "CFLAGS_Release not set")
endif()

if(NOT CXXFLAGS_Release)
    message(FATAL_ERROR "CXXFLAGS_Release not set")
endif()

block()
    # Relative fixtures keep the tested spelling independent of spaces in parent directories.
    set(CURRENT_INSTALLED_DIR "installed with spaces")
    file(MAKE_DIRECTORY "${CURRENT_INSTALLED_DIR}/lib/manual-link" "${CURRENT_INSTALLED_DIR}/debug/lib/manual-link")
    set(VCPKG_TARGET_IS_WINDOWS TRUE)
    set(VCPKG_DETECTED_CMAKE_LIBRARY_PATH_FLAG "-LIBPATH:")
    set(VCPKG_COMBINED_SHARED_LINKER_FLAGS_DEBUG "-debug -INCREMENTAL")
    set(VCPKG_COMBINED_SHARED_LINKER_FLAGS_RELEASE "-release")

    foreach(config IN ITEMS DEBUG RELEASE)
        z_vcpkg_make_prepare_compile_flags(COMPILER_FRONTEND MSVC CONFIG "${config}" FLAGS_OUT flags_out)
        if(config STREQUAL "DEBUG")
            set(expected "-Xlinker -Xlinker -Xlinker -debug -Xlinker -Xlinker -Xlinker -INCREMENTAL")
        else()
            set(expected "-Xlinker -Xlinker -Xlinker -release")
        endif()
        unit_test_check_variable_equal([[]] LDFLAGS_${config} "${expected}")
    endforeach()

    set(VCPKG_DETECTED_CMAKE_LIBRARY_PATH_FLAG "-L")
    z_vcpkg_make_prepare_compile_flags(COMPILER_FRONTEND GCC CONFIG DEBUG FLAGS_OUT flags_out)
    string(REPLACE " " "\\ " escaped_dir "${CURRENT_INSTALLED_DIR}")
    set(expected "-L${escaped_dir}/debug/lib -L${escaped_dir}/debug/lib/manual-link -debug -INCREMENTAL")
    unit_test_check_variable_equal([[]] LDFLAGS_DEBUG "${expected}")
endblock()

block()
    set(CURRENT_INSTALLED_DIR "installed_no_spaces")
    file(MAKE_DIRECTORY "${CURRENT_INSTALLED_DIR}/lib/manual-link" "${CURRENT_INSTALLED_DIR}/debug/lib/manual-link")
    set(VCPKG_TARGET_IS_WINDOWS TRUE)
    set(VCPKG_DETECTED_CMAKE_LIBRARY_PATH_FLAG "-LIBPATH:")
    set(VCPKG_COMBINED_SHARED_LINKER_FLAGS_DEBUG "-LIBPATH:C:/fallback -debug")
    set(VCPKG_COMBINED_SHARED_LINKER_FLAGS_RELEASE "-LIBPATH:C:/fallback -release")

    z_vcpkg_make_prepare_compile_flags(COMPILER_FRONTEND MSVC CONFIG DEBUG FLAGS_OUT flags_out)
    set(expected "-Xlinker -Xlinker -Xlinker -LIBPATH:${CURRENT_INSTALLED_DIR}/debug/lib -Xlinker -Xlinker -Xlinker -LIBPATH:${CURRENT_INSTALLED_DIR}/debug/lib/manual-link -Xlinker -Xlinker -Xlinker -LIBPATH:C:/fallback -Xlinker -Xlinker -Xlinker -debug")
    unit_test_check_variable_equal([[]] LDFLAGS_DEBUG "${expected}")

    z_vcpkg_make_prepare_compile_flags(COMPILER_FRONTEND MSVC CONFIG RELEASE FLAGS_OUT flags_out)
    set(expected "-Xlinker -Xlinker -Xlinker -LIBPATH:${CURRENT_INSTALLED_DIR}/lib -Xlinker -Xlinker -Xlinker -LIBPATH:${CURRENT_INSTALLED_DIR}/lib/manual-link -Xlinker -Xlinker -Xlinker -LIBPATH:C:/fallback -Xlinker -Xlinker -Xlinker -release")
    unit_test_check_variable_equal([[]] LDFLAGS_RELEASE "${expected}")
endblock()

block()
    set(CURRENT_INSTALLED_DIR "installed with spaces")
    file(MAKE_DIRECTORY "${CURRENT_INSTALLED_DIR}/lib/manual-link" "${CURRENT_INSTALLED_DIR}/debug/lib/manual-link")
    set(VCPKG_TARGET_IS_WINDOWS FALSE)
    set(path_suffix_DEBUG "/debug")
    set(path_suffix_RELEASE "")
    vcpkg_backup_env_variables(VARS INCLUDE C_INCLUDE_PATH CPLUS_INCLUDE_PATH LIB LIBPATH LIBRARY_PATH CPPFLAGS CPPFLAGS_FOR_BUILD CFLAGS CFLAGS_FOR_BUILD CXXFLAGS RCFLAGS LDFLAGS LDFLAGS_FOR_BUILD ARFLAGS)

    foreach(config IN ITEMS DEBUG RELEASE)
        set(ENV{LIB} "")
        set(ENV{LIBPATH} "")
        set(ENV{LIBRARY_PATH} "")
        z_vcpkg_make_prepare_env("${config}")
        foreach(env_var IN ITEMS LIB LIBPATH LIBRARY_PATH)
            cmake_path(CONVERT "$ENV{${env_var}}" TO_CMAKE_PATH_LIST actual_entries NORMALIZE)
            set(expected_entries
                "${CURRENT_INSTALLED_DIR}${path_suffix_${config}}/lib"
                "${CURRENT_INSTALLED_DIR}${path_suffix_${config}}/lib/manual-link"
            )
            unit_test_check_variable_equal([[]] actual_entries "${expected_entries}")
        endforeach()
    endforeach()

    vcpkg_restore_env_variables(VARS INCLUDE C_INCLUDE_PATH CPLUS_INCLUDE_PATH LIB LIBPATH LIBRARY_PATH CPPFLAGS CPPFLAGS_FOR_BUILD CFLAGS CFLAGS_FOR_BUILD CXXFLAGS RCFLAGS LDFLAGS LDFLAGS_FOR_BUILD ARFLAGS)
endblock()

unit_test_report_result()
