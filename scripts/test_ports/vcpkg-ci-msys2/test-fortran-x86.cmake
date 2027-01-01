include("${SCRIPTS}/cmake/z_vcpkg_function_arguments.cmake")
include("${SCRIPTS}/cmake/vcpkg_list.cmake")
include("${SCRIPTS}/cmake/vcpkg_find_fortran.cmake")

set(CURRENT_BUILDTREES_DIR "${CMAKE_CURRENT_BINARY_DIR}")
set(TARGET_TRIPLET x86-windows)
set(VCPKG_TARGET_ARCHITECTURE x86)
set(VCPKG_PROVIDED_FORTRAN "${PROVIDED}")
set(CMAKE_HOST_WIN32 ON)

vcpkg_find_fortran(args)
if(VCPKG_USE_INTERNAL_Fortran OR args)
    message(FATAL_ERROR "External x86 Fortran must not acquire or configure an internal compiler.")
endif()
