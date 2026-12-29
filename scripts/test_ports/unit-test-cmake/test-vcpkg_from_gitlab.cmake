block(SCOPE_FOR VARIABLES)

get_property(gitlab_test_spdx_resources GLOBAL PROPERTY Z_VCPKG_SPDX_OBJECTS)

function(z_vcpkg_download_distfile out_var)
    cmake_parse_arguments(PARSE_ARGV 1 "arg" "SKIP_SHA512;ALWAYS_REDOWNLOAD" "FILENAME;SHA512" "URLS;HEADERS")
    foreach(variable IN ITEMS urls filename sha512 headers skip_sha512 redownload)
        if(variable STREQUAL "skip_sha512")
            set(value "${arg_SKIP_SHA512}")
        elseif(variable STREQUAL "redownload")
            set(value "${arg_ALWAYS_REDOWNLOAD}")
        else()
            string(TOUPPER "${variable}" uppercase_variable)
            set(value "${arg_${uppercase_variable}}")
        endif()
        set_property(GLOBAL PROPERTY "gitlab_test_download_${variable}" "${value}")
    endforeach()
    set("${out_var}" "test-archive" PARENT_SCOPE)
endfunction()

function(vcpkg_extract_source_archive_ex)
    cmake_parse_arguments(PARSE_ARGV 0 "arg" "" "OUT_SOURCE_PATH;ARCHIVE;REF;WORKING_DIRECTORY" "PATCHES")
    set_property(GLOBAL PROPERTY gitlab_test_archive "${arg_ARCHIVE}")
    set_property(GLOBAL PROPERTY gitlab_test_ref "${arg_REF}")
    set_property(GLOBAL PROPERTY gitlab_test_patches "${arg_PATCHES}")
    set_property(GLOBAL PROPERTY gitlab_test_working_directory "${arg_WORKING_DIRECTORY}")
    set("${arg_OUT_SOURCE_PATH}" "test-source" PARENT_SCOPE)
endfunction()

function(gitlab_test_download)
    vcpkg_from_gitlab(
        GITLAB_URL https://gitlab.example.com
        REPO group/subgroup/project
        OUT_SOURCE_PATH gitlab_test_source
        REF v1.2.3
        SHA512 test-checksum
        HEAD_REF main
        ${ARGN}
    )
    set(gitlab_test_source "${gitlab_test_source}" PARENT_SCOPE)
    foreach(variable IN ITEMS download_urls download_filename download_sha512 download_headers
                             download_skip_sha512 download_redownload archive ref patches working_directory)
        get_property(value GLOBAL PROPERTY "gitlab_test_${variable}")
        set("gitlab_test_${variable}" "${value}" PARENT_SCOPE)
    endforeach()
endfunction()

set(VCPKG_USE_HEAD_VERSION OFF)
unit_test_check_variable_equal([[gitlab_test_download(FILE_DISAMBIGUATOR 1 PATCHES patch-one.patch patch-two.patch AUTHORIZATION_TOKEN test-token)]]
    gitlab_test_download_urls "https://gitlab.example.com/group/subgroup/project/-/archive/v1.2.3/project-v1.2.3.tar.gz?format=tar.gz")
unit_test_check_variable_equal([[gitlab_test_download()]]
    gitlab_test_download_filename "group-subgroup-project-v1.2.3.tar.gz")
unit_test_check_variable_equal([[gitlab_test_download(FILE_DISAMBIGUATOR 1)]]
    gitlab_test_download_filename "group-subgroup-project-v1.2.3-1.tar.gz")
unit_test_check_variable_equal([[gitlab_test_download()]]
    gitlab_test_download_sha512 "test-checksum")
unit_test_check_variable_equal([[gitlab_test_download()]]
    gitlab_test_archive "test-archive")
unit_test_check_variable_equal([[gitlab_test_download()]]
    gitlab_test_ref "v1.2.3")
unit_test_check_variable_equal([[gitlab_test_download()]]
    gitlab_test_source "test-source")
unit_test_check_variable_equal([[gitlab_test_download(AUTHORIZATION_TOKEN test-token)]]
    gitlab_test_download_headers "PRIVATE-TOKEN: test-token")
unit_test_check_variable_equal([[gitlab_test_download(PATCHES patch-one.patch patch-two.patch)]]
    gitlab_test_patches "patch-one.patch;patch-two.patch")

set(VCPKG_USE_HEAD_VERSION ON)
set(VCPKG_HEAD_VERSION "already-known")
unit_test_check_variable_equal([[gitlab_test_download(FILE_DISAMBIGUATOR 1)]]
    gitlab_test_download_urls "https://gitlab.example.com/group/subgroup/project/-/archive/main/project-main.tar.gz?format=tar.gz")
unit_test_check_variable_equal([[gitlab_test_download(FILE_DISAMBIGUATOR 1)]]
    gitlab_test_download_filename "group-subgroup-project-main.tar.gz")
unit_test_check_variable_equal([[gitlab_test_download()]]
    gitlab_test_download_skip_sha512 "TRUE")
unit_test_check_variable_equal([[gitlab_test_download()]]
    gitlab_test_download_redownload "TRUE")
unit_test_check_variable_equal([[gitlab_test_download()]]
    gitlab_test_working_directory "${CURRENT_BUILDTREES_DIR}/src/head")

set_property(GLOBAL PROPERTY Z_VCPKG_SPDX_OBJECTS "${gitlab_test_spdx_resources}")

endblock()

include("${SCRIPTS}/cmake/vcpkg_download_distfile.cmake")
include("${SCRIPTS}/cmake/vcpkg_extract_source_archive_ex.cmake")
