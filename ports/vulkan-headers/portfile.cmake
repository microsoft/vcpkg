# ==============================================================================
# Use the updater script to bump all Vulkan SDK ports together:
#   python <vcpkg-root>/scripts/update_vulkan_sdk.py
# ==============================================================================

set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO KhronosGroup/Vulkan-Headers
    REF "vulkan-sdk-${VERSION}"
    SHA512 9240ff52138e910394de1d27093ed8a412decb5b5bbd3160d01a7e2a33bf3096b59ffadab86734d2a97b0bff86eb41b06ada0e23f4f88d36fcc4eb0d56cc2ed2
    HEAD_REF main
)

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DVULKAN_HEADERS_ENABLE_MODULE=OFF
        -DVULKAN_HEADERS_ENABLE_TESTS=OFF
)
vcpkg_cmake_install()

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/LICENSE.md"
    "${SOURCE_PATH}/LICENSES/Apache-2.0.txt"
    "${SOURCE_PATH}/LICENSES/MIT.txt"
)
