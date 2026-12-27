cmake_minimum_required(VERSION 3.18)
project(vcpkg-ci-firebird LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 11)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(unofficial-firebird CONFIG REQUIRED)

add_executable(main main.cpp)
target_link_libraries(main PRIVATE unofficial::firebird::fbclient)
