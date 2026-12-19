cmake_minimum_required(VERSION 3.16)
project(sqlcipher LANGUAGES C)

include(GNUInstallDirs)
find_package(OpenSSL 3.0 REQUIRED COMPONENTS Crypto)
if(NOT WIN32)
    find_package(Threads REQUIRED)
endif()

option(WITH_FTS5 "Enable FTS5" OFF)
option(WITH_GEOPOLY "Enable Geopoly" OFF)
option(WITH_JSON1 "Retain the legacy JSON1 feature" OFF)
option(SQLCIPHER_BUILD_TOOL "Build the SQLCipher CLI" OFF)

function(sqlcipher_configure_target target)
    target_compile_definitions(${target} PRIVATE
        SQLITE_HAS_CODEC
        SQLITE_TEMP_STORE=2
        SQLITE_THREADSAFE=1
        SQLITE_EXTRA_INIT=sqlcipher_extra_init
        SQLITE_EXTRA_INIT_MUTEXED=sqlcipher_extra_init
        SQLITE_EXTRA_SHUTDOWN=sqlcipher_extra_shutdown
        SQLCIPHER_CRYPTO_OPENSSL
        SQLITE_ENABLE_RTREE
        SQLITE_ENABLE_UNLOCK_NOTIFY
        SQLITE_ENABLE_COLUMN_METADATA
        $<$<CONFIG:Debug>:SQLITE_DEBUG>
    )
    if(WITH_FTS5)
        target_compile_definitions(${target} PRIVATE SQLITE_ENABLE_FTS5)
    endif()
    if(WITH_GEOPOLY)
        target_compile_definitions(${target} PRIVATE SQLITE_ENABLE_GEOPOLY)
    endif()
    # JSON has been enabled by default since SQLite 3.38. The feature is
    # retained in the manifest for compatibility with existing consumers.
    if(WITH_JSON1)
        target_compile_definitions(${target} PRIVATE SQLITE_ENABLE_JSON1)
    endif()
    target_link_libraries(${target} PRIVATE OpenSSL::Crypto)
    if(NOT WIN32)
        target_compile_definitions(${target} PRIVATE HAVE_USLEEP=1 HAVE_LOCALTIME_R=1)
        target_link_libraries(${target} PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
        if(NOT APPLE)
            target_link_libraries(${target} PRIVATE m)
        endif()
    endif()
endfunction()

add_library(sqlcipher sqlite3.c)
sqlcipher_configure_target(sqlcipher)
# The public header guards sqlite3_key()/sqlite3_rekey() with this macro.
target_compile_definitions(sqlcipher INTERFACE SQLITE_HAS_CODEC)
target_include_directories(sqlcipher INTERFACE
    "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>"
)
if(BUILD_SHARED_LIBS)
    if(WIN32)
        target_compile_definitions(sqlcipher PRIVATE "SQLITE_API=__declspec(dllexport)")
        target_compile_definitions(sqlcipher INTERFACE "SQLITE_API=__declspec(dllimport)")
    elseif(UNIX)
        target_compile_definitions(sqlcipher PRIVATE "SQLITE_API=__attribute__((visibility(\"default\")))")
    endif()
endif()

if(SQLCIPHER_BUILD_TOOL)
    # The upstream shell calls internal SQLCipher functions (e.g.
    # sqlcipher_version) which are not part of the DLL's public API.
    # Follow upstream and compile the amalgamation directly into the CLI.
    add_executable(sqlcipher-bin shell.c sqlite3.c)
    sqlcipher_configure_target(sqlcipher-bin)
    install(TARGETS sqlcipher-bin RUNTIME DESTINATION tools/sqlcipher)
endif()

set(prefix "${CMAKE_INSTALL_PREFIX}")
set(exec_prefix "\${prefix}")
# Keep the alternative SQLite implementation out of automatic linking.
set(SQLCIPHER_INSTALL_LIBDIR "${CMAKE_INSTALL_LIBDIR}/manual-link")
set(libdir "\${exec_prefix}/${SQLCIPHER_INSTALL_LIBDIR}")
set(includedir "\${prefix}/${CMAKE_INSTALL_INCLUDEDIR}")
set(SQLCIPHER_PC_CFLAGS "")
if(WIN32 AND BUILD_SHARED_LIBS)
    # Match the imported CMake target for consumers of the Windows DLL.
    set(SQLCIPHER_PC_CFLAGS " -DSQLITE_API=__declspec\\(dllimport\\)")
endif()
set(SQLCIPHER_PRIVATE_LIBS "")
if(NOT WIN32)
    if(CMAKE_THREAD_LIBS_INIT)
        string(APPEND SQLCIPHER_PRIVATE_LIBS " ${CMAKE_THREAD_LIBS_INIT}")
    endif()
    foreach(dl_library IN LISTS CMAKE_DL_LIBS)
        string(APPEND SQLCIPHER_PRIVATE_LIBS " -l${dl_library}")
    endforeach()
    if(NOT APPLE)
        string(APPEND SQLCIPHER_PRIVATE_LIBS " -lm")
    endif()
endif()
string(STRIP "${SQLCIPHER_PRIVATE_LIBS}" SQLCIPHER_PRIVATE_LIBS)
configure_file(sqlcipher.pc.in sqlcipher.pc @ONLY)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/sqlcipher.pc" DESTINATION "${CMAKE_INSTALL_LIBDIR}/pkgconfig")

install(TARGETS sqlcipher EXPORT sqlcipher-targets
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
    LIBRARY DESTINATION "${SQLCIPHER_INSTALL_LIBDIR}"
    ARCHIVE DESTINATION "${SQLCIPHER_INSTALL_LIBDIR}"
)
install(FILES sqlite3.h sqlite3ext.h DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/sqlcipher")
install(EXPORT sqlcipher-targets NAMESPACE sqlcipher::
    FILE sqlcipher-targets.cmake DESTINATION share/sqlcipher)
