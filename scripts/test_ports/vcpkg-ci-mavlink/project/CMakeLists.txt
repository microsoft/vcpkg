cmake_minimum_required(VERSION 3.30)
project(vcpkg-ci-mavlink LANGUAGES CXX)

find_package(MAVLink CONFIG REQUIRED)

# One source per dialect, naming every enum entry and message of the dialect and of the
# dialects it includes: it compiles only if the dialect's mavlink.h declares them all.
set(definitions "${MAVLink_DIR}/message_definitions/v1.0")
file(GLOB dialect_files "${definitions}/*.xml")
set(sources "")
foreach(dialect_file IN LISTS dialect_files)
    get_filename_component(dialect "${dialect_file}" NAME_WE)
    set(pending "${dialect}")
    set(visited "")
    set(entries "")
    set(messages "")
    while(pending)
        list(POP_FRONT pending current)
        if(current IN_LIST visited)
            continue()
        endif()
        list(APPEND visited "${current}")
        file(READ "${definitions}/${current}.xml" xml)
        string(REGEX REPLACE "<!--([^-]|-[^-])*-->" "" xml "${xml}")
        string(REGEX MATCHALL "<include>[^<]+</include>" includes "${xml}")
        list(TRANSFORM includes REPLACE "<include>(.+)\\.xml</include>" "\\1")
        list(APPEND pending ${includes})
        string(REGEX MATCHALL "<entry[ \t\r\n][^>]*name=\"[A-Za-z0-9_]+\"" found "${xml}")
        list(TRANSFORM found REPLACE ".*name=\"([A-Za-z0-9_]+)\"" "\\1")
        list(APPEND entries ${found})
        string(REGEX MATCHALL "<message[ \t\r\n][^>]*name=\"[A-Za-z0-9_]+\"" found "${xml}")
        list(TRANSFORM found REPLACE ".*name=\"([A-Za-z0-9_]+)\"" "MAVLINK_MSG_ID_\\1")
        list(APPEND messages ${found})
    endwhile()
    list(APPEND entries 0)
    list(APPEND messages 0)
    list(JOIN entries ",\n        " entries)
    list(JOIN messages ",\n        " messages)
    file(CONFIGURE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/${dialect}.cpp" @ONLY CONTENT [[
#include <mavlink/@dialect@/mavlink.h>

unsigned long long mavlink_ci_@dialect@()
{
    const long long entries[] = {
        @entries@
    };
    const unsigned messages[] = {
        @messages@
    };
    return sizeof(entries) + sizeof(messages);
}
]])
    list(APPEND sources "${CMAKE_CURRENT_BINARY_DIR}/${dialect}.cpp")
endforeach()

add_library(dialects STATIC ${sources})
target_link_libraries(dialects PRIVATE MAVLink::mavlink)
