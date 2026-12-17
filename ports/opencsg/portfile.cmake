# The OpenCSG source file include a packaged version of Glad. This is usually against vcpkg's 
# policy on vendored dependnecies. However, the bundlded Glad source files ahve been modified
# to declare all the symbols in a namespace which prevents easily replacing it with the vcpkg's 
# port of Glad and actually makes it fully internal, it is not exposed on the consumer's side
# and cannot interfer with other versions of Glad the user might install. As such, this port
# will use the packaged version of Glad that comes with the lib's sources.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

string(REPLACE "." "-" VERSION_CSG "${VERSION}")

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO floriankirsch/OpenCSG
    REF "opencsg-${VERSION_CSG}-release"
    SHA512 03b33dc1f2b04e94490fdcac2d1dc25ecd8608706f0510dc0c6c3b5e51f031c4f8dae5f29ee72e47c15b67cf13f3f2dd82777686260179b95d83086db44f6aea
    HEAD_REF master
    PATCHES
        illegal_char.patch
)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS_DEBUG
        -DDISABLE_INSTALL_HEADERS=ON
)

vcpkg_cmake_install()

vcpkg_install_copyright(
    COMMENT "The bundled GLAD sources include Apache-2.0 AND MIT licensed code, but upstream does not provide their complete license texts as separate files." 
    FILE_LIST
        "${SOURCE_PATH}/doc/license/gpl-2.0.txt" 
        "${SOURCE_PATH}/doc/license/gpl-3.0.txt"
        "${SOURCE_PATH}/src/glad/include/glad/gl.h"
        "${SOURCE_PATH}/src/glad/include/KHR/khrplatform.h"
)
