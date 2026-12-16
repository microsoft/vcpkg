# z_vcpkg_configure_cmake_build_cmakecache

block(SCOPE_FOR VARIABLES)

vcpkg_find_acquire_program(NINJA)

set(test_dir "${CURRENT_BUILDTREES_DIR}/z_vcpkg_configure_cmake_build_cmakecache-test")
file(REMOVE_RECURSE "${test_dir}")
file(MAKE_DIRECTORY "${test_dir}/rel/vcpkg-parallel-configure")

file(WRITE "${test_dir}/capture.cmake" [[
file(WRITE "${OUT_FILE}"
    "CWD=[${CMAKE_CURRENT_BINARY_DIR}]\n"
    "ARG_PLAIN=[${ARG_PLAIN}]\n"
    "ARG_SPACE=[${ARG_SPACE}]\n"
    "ARG_QUOTE=[${ARG_QUOTE}]\n"
    "ARG_BS_QUOTE=[${ARG_BS_QUOTE}]\n"
    "ARG_DOLLAR=[${ARG_DOLLAR}]\n"
    "ARG_SQUOTE=[${ARG_SQUOTE}]\n"
    "ARG_SEMI=[${ARG_SEMI}]\n"
    "ARG_EMPTY=[${ARG_EMPTY}]\n"
    "ARG_PERCENT=[${ARG_PERCENT}]\n"
)
]])

set(out_file "${test_dir}/captured.txt")
vcpkg_list(SET rel_command
    "${CMAKE_COMMAND}"
    "-DOUT_FILE=${out_file}"
    "-DARG_PLAIN=hello"
    "-DARG_SPACE=path with spaces"
    "-DARG_QUOTE=a\"b \"c d\""
    "-DARG_BS_QUOTE=a\\\"b\\\\\"c"
    "-DARG_DOLLAR=e$<SEMICOLON>f$ORIGIN"
    "-DARG_SQUOTE=it's 'quoted'"
    "-DARG_SEMI=x;y;z"
    "-DARG_EMPTY="
    "-DARG_PERCENT=%PATH%"
    -P "${test_dir}/capture.cmake"
)

set(ninja_contents "rule CreateProcess\n  command = \$process\n\n")
z_vcpkg_configure_cmake_build_cmakecache(ninja_contents ".." "rel" "${test_dir}/rel/vcpkg-parallel-configure")
file(WRITE "${test_dir}/rel/vcpkg-parallel-configure/build.ninja" "${ninja_contents}")

unit_test_ensure_success([[
    vcpkg_execute_required_process(
        COMMAND "${NINJA}" -v
        WORKING_DIRECTORY "${test_dir}/rel/vcpkg-parallel-configure"
        LOGNAME "test-z_vcpkg_configure_cmake_build_cmakecache"
    )
]])

file(READ "${out_file}" actual_output)
string(CONCAT expected_output
    "CWD=[${test_dir}/rel]\n"
    "ARG_PLAIN=[hello]\n"
    "ARG_SPACE=[path with spaces]\n"
    "ARG_QUOTE=[a\"b \"c d\"]\n"
    "ARG_BS_QUOTE=[a\\\"b\\\\\"c]\n"
    "ARG_DOLLAR=[e$<SEMICOLON>f$ORIGIN]\n"
    "ARG_SQUOTE=[it's 'quoted']\n"
    "ARG_SEMI=[x;y;z]\n"
    "ARG_EMPTY=[]\n"
    "ARG_PERCENT=[%PATH%]\n"
)

unit_test_check_variable_equal([[]] actual_output "${expected_output}")

# Verify non-zero exit code from the configure command fails the ninja build
file(WRITE "${test_dir}/fail.cmake" "message(FATAL_ERROR \"intentional failure\")\n")
vcpkg_list(SET fail_command
    "${CMAKE_COMMAND}"
    -P "${test_dir}/fail.cmake"
)
set(fail_ninja_contents "rule CreateProcess\n  command = \$process\n\n")
z_vcpkg_configure_cmake_build_cmakecache(fail_ninja_contents ".." "fail" "${test_dir}/rel/vcpkg-parallel-configure")
file(WRITE "${test_dir}/rel/vcpkg-parallel-configure/build.ninja" "${fail_ninja_contents}")

unit_test_ensure_fatal_error([[
    vcpkg_execute_required_process(
        COMMAND "${NINJA}" -v
        WORKING_DIRECTORY "${test_dir}/rel/vcpkg-parallel-configure"
        LOGNAME "test-z_vcpkg_configure_cmake_build_cmakecache-fail"
    )
]])

endblock()
