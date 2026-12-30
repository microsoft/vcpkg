block(SCOPE_FOR VARIABLES)

set(CURRENT_BUILDTREES_DIR "${CURRENT_BUILDTREES_DIR}/parallel-configure-test")
set(source_dir "${CURRENT_BUILDTREES_DIR}/source with spaces")
unset(VCPKG_BUILD_TYPE)

file(WRITE "${source_dir}/CMakeLists.txt" [[
cmake_minimum_required(VERSION 3.16)
project(parallel_configure_test NONE)
if(ARG_FAIL)
    message(FATAL_ERROR "Intentional parallel configure failure")
endif()
if(DEFINED CACHE{COMMAND})
    message(FATAL_ERROR "-U COMMAND did not remove the COMMAND cache entry")
endif()
string(HEX "${ARG_MULTILINE}" multiline_hex)
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/captured.txt"
    "BUILD_TYPE=[${CMAKE_BUILD_TYPE}]\n"
    "ARG_PLAIN=[${ARG_PLAIN}]\n"
    "ARG_SPACE=[${ARG_SPACE}]\n"
    "ARG_QUOTE=[${ARG_QUOTE}]\n"
    "ARG_BS_QUOTE=[${ARG_BS_QUOTE}]\n"
    "ARG_DOLLAR=[${ARG_DOLLAR}]\n"
    "ARG_SQUOTE=[${ARG_SQUOTE}]\n"
    "ARG_SEMI=[${ARG_SEMI}]\n"
    "ARG_EMPTY=[${ARG_EMPTY}]\n"
    "ARG_PERCENT=[${ARG_PERCENT}]\n"
    "ARG_TEMPLATE=[${ARG_TEMPLATE}]\n"
    "ARG_MULTILINE_HEX=[${multiline_hex}]\n"
    "MSVC_RUNTIME=[${CMAKE_MSVC_RUNTIME_LIBRARY}]\n"
)
]])

set(runtime_expression "MultiThreaded$<$<CONFIG:Debug>:Debug>")

unit_test_ensure_success([[
    vcpkg_cmake_configure(
        SOURCE_PATH "${source_dir}"
        GENERATOR Ninja
        LOGFILE_BASE test-configure-ninja
        OPTIONS
            "-DARG_PLAIN=hello"
            "-DARG_SPACE=path with spaces"
            "-DARG_QUOTE=a\"b \"c d\""
            "-DARG_BS_QUOTE=a\\\"b\\\\\"c"
            "-DARG_DOLLAR=e$<SEMICOLON>f$ORIGIN"
            "-DARG_SQUOTE=it's 'quoted'"
            "-DARG_SEMI=x;y;z"
            "-DARG_EMPTY="
            "-DARG_PERCENT=%PATH%"
            "-DARG_TEMPLATE=@CMAKE_COMMAND@"
            "-DARG_MULTILINE=one\ntwo\r\nthree"
            -DCOMMAND=must-be-unset -U COMMAND
        OPTIONS_DEBUG "-DCMAKE_MSVC_RUNTIME_LIBRARY=${runtime_expression}"
        OPTIONS_RELEASE "-DCMAKE_MSVC_RUNTIME_LIBRARY=${runtime_expression}DLL"
        MAYBE_UNUSED_VARIABLES COMMAND
    )
]])

string(CONCAT expected_options
    "ARG_PLAIN=[hello]\n"
    "ARG_SPACE=[path with spaces]\n"
    "ARG_QUOTE=[a\"b \"c d\"]\n"
    "ARG_BS_QUOTE=[a\\\"b\\\\\"c]\n"
    "ARG_DOLLAR=[e$<SEMICOLON>f$ORIGIN]\n"
    "ARG_SQUOTE=[it's 'quoted']\n"
    "ARG_SEMI=[x;y;z]\n"
    "ARG_EMPTY=[]\n"
    "ARG_PERCENT=[%PATH%]\n"
    "ARG_TEMPLATE=[@CMAKE_COMMAND@]\n"
    "ARG_MULTILINE_HEX=[6f6e650a74776f0d0a7468726565]\n"
)

file(READ "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-dbg/captured.txt" actual_debug)
file(READ "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel/captured.txt" actual_release)
unit_test_check_variable_equal([[]] actual_debug "BUILD_TYPE=[Debug]\n${expected_options}MSVC_RUNTIME=[${runtime_expression}]\n")
unit_test_check_variable_equal([[]] actual_release "BUILD_TYPE=[Release]\n${expected_options}MSVC_RUNTIME=[${runtime_expression}DLL]\n")

unset(Z_VCPKG_CMAKE_GENERATOR CACHE)
set(VCPKG_BUILD_TYPE release)
unit_test_ensure_fatal_error([[
    vcpkg_cmake_configure(
        SOURCE_PATH "${source_dir}"
        GENERATOR Ninja
        LOGFILE_BASE test-configure-ninja-fail
        OPTIONS -DARG_FAIL=ON
    )
]])
unset(Z_VCPKG_CMAKE_GENERATOR CACHE)
file(READ "${CURRENT_BUILDTREES_DIR}/test-configure-ninja-fail-out.log" failure_log)
string(FIND "${failure_log}" "Intentional parallel configure failure" failure_message)
unit_test_check_variable_not_equal([[]] failure_message "-1")

endblock()
