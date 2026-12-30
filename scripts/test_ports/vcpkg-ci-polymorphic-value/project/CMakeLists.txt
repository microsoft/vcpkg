cmake_minimum_required(VERSION 3.20)
project(vcpkg_ci_polymorphic_value LANGUAGES CXX)

find_package(polymorphic_value 1.0.0 REQUIRED)

add_executable(main main.cpp)
target_link_libraries(main PRIVATE polymorphic_value::polymorphic_value)
