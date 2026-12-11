vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO johnwason/drekar-launch-process-cpp
    REF "v${VERSION}"
    SHA512 4e0e693d4feb79e6bddea3f95e326d10d33a6b937ab4d66c6e060fb7a6ee96f63373475197ce64a9178d58aeae957bdc43181ddb3cabdef450960bc077093ff5
    HEAD_REF master
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_TESTING=OFF
)

vcpkg_cmake_install()

vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/${PORT} )

vcpkg_copy_pdbs()

file(REMOVE_RECURSE ${CURRENT_PACKAGES_DIR}/debug/include)
file(REMOVE_RECURSE ${CURRENT_PACKAGES_DIR}/debug/share)

file(INSTALL "${SOURCE_PATH}/LICENSE.txt" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}" RENAME copyright)
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
