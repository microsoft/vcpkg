cmake_minimum_required(VERSION 3.18)
project(maithgl-test C CXX)

find_package(MathGL2 CONFIG REQUIRED)

add_executable(main main.cpp)
target_link_libraries(main PRIVATE $<IF:$<TARGET_EXISTS:mgl>,mgl,mgl-static>)

# Test CMake configuration for other non-interface targets
add_executable(link-all EXCLUDE_FROM_ALL main.cpp)
foreach(lib IN ITEMS glut wx qt5)
	target_link_libraries(main PRIVATE $<IF:$<TARGET_EXISTS:mgl-${lib}>,mgl-${lib},mgl-${lib}-static>)
endforeach()
