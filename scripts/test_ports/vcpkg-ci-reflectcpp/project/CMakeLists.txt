cmake_minimum_required(VERSION 3.23)
project(vcpkg_ci_reflectcpp LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(reflectcpp CONFIG REQUIRED)

add_executable(vcpkg_ci_reflectcpp main.cpp)
target_link_libraries(vcpkg_ci_reflectcpp PRIVATE reflectcpp::reflectcpp)
