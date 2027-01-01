cmake_minimum_required(VERSION 3.20)
project(vcpkg_ci_cocoyaxi LANGUAGES CXX)

find_package(coost REQUIRED CONFIG)

add_executable(userTarget main.cpp)
target_link_libraries(userTarget coost::co)
