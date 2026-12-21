cmake_minimum_required(VERSION 3.16)
project(vcpkg-ci-libyuv CXX)

find_package(libyuv CONFIG REQUIRED)

add_executable(main main.cpp)
target_link_libraries(main PRIVATE yuv)
