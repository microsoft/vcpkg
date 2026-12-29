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
    if(arg_FILENAME MATCHES "\\.version$")
        set_property(GLOBAL PROPERTY gitlab_test_version_urls "${arg_URLS}")
        set_property(GLOBAL PROPERTY gitlab_test_version_filename "${arg_FILENAME}")
        set("${out_var}" "${CURRENT_BUILDTREES_DIR}/gitlab-test-version.json" PARENT_SCOPE)
    else()
        set("${out_var}" "test-archive" PARENT_SCOPE)
    endif()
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
    set(gitlab_test_head_version "${VCPKG_HEAD_VERSION}" PARENT_SCOPE)
    foreach(variable IN ITEMS download_urls download_filename download_sha512 download_headers
                             download_skip_sha512 download_redownload archive ref patches working_directory
                             version_urls version_filename)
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

unit_test_check_variable_equal([[gitlab_test_download(USE_BZIP2)]]
    gitlab_test_download_urls "https://gitlab.example.com/group/subgroup/project/-/archive/v1.2.3/project-v1.2.3.tar.bz2?format=tar.bz2")
unit_test_check_variable_equal([[gitlab_test_download(USE_BZIP2)]]
    gitlab_test_download_filename "group-subgroup-project-v1.2.3.tar.bz2")
unit_test_check_variable_equal([[gitlab_test_download(USE_BZIP2 FILE_DISAMBIGUATOR 1)]]
    gitlab_test_download_filename "group-subgroup-project-v1.2.3-1.tar.bz2")
unit_test_check_variable_equal([[gitlab_test_download(USE_BZIP2)]]
    gitlab_test_download_sha512 "test-checksum")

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
unit_test_check_variable_equal([[gitlab_test_download(USE_BZIP2 FILE_DISAMBIGUATOR 1)]]
    gitlab_test_download_urls "https://gitlab.example.com/group/subgroup/project/-/archive/main/project-main.tar.bz2?format=tar.bz2")
unit_test_check_variable_equal([[gitlab_test_download(USE_BZIP2 FILE_DISAMBIGUATOR 1)]]
    gitlab_test_download_filename "group-subgroup-project-main.tar.bz2")

unset(VCPKG_HEAD_VERSION)
file(WRITE "${CURRENT_BUILDTREES_DIR}/gitlab-test-version.json" [[{"id":"abc123"}]])
unit_test_check_variable_equal([[gitlab_test_download(USE_BZIP2)]]
    gitlab_test_version_urls "https://gitlab.example.com/api/v4/projects/%67%72%6f%75%70%2f%73%75%62%67%72%6f%75%70%2f%70%72%6f%6a%65%63%74/repository/branches/main")
unit_test_check_variable_equal([[gitlab_test_download(USE_BZIP2)]]
    gitlab_test_version_filename "group-subgroup-project-main.tar.bz2.version")
unit_test_check_variable_equal([[gitlab_test_download(USE_BZIP2)]]
    gitlab_test_head_version "abc123")
file(REMOVE "${CURRENT_BUILDTREES_DIR}/gitlab-test-version.json")

set_property(GLOBAL PROPERTY Z_VCPKG_SPDX_OBJECTS "${gitlab_test_spdx_resources}")

endblock()

include("${SCRIPTS}/cmake/vcpkg_download_distfile.cmake")
include("${SCRIPTS}/cmake/vcpkg_extract_source_archive_ex.cmake")
