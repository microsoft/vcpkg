cmake_minimum_required(VERSION 3.20)
project(vcpkg_ci_vowpal_wabbit LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 14)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(VowpalWabbit CONFIG REQUIRED)

add_executable(vcpkg_ci_vowpal_wabbit main.cpp)
target_link_libraries(vcpkg_ci_vowpal_wabbit PRIVATE VowpalWabbit::vw_core)
