set(VCPKG_BUILD_TYPE release) # header-only

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO mavlink/mavlink
    REF 87da370c02e40f6f9a2eacf1b162d7f07e640467
    SHA512 4307ce27d4a4b475ffe4ac4a6a8b500b7867634c5607fd9d5212b711ae3816d28d8382813f5285e2b1ee9a840b5477e85ab97ce4b7fcec1bbd0fdd2e1b39b5b0
    HEAD_REF master
    PATCHES
        no-pip.patch
)

vcpkg_from_github(
    OUT_SOURCE_PATH PYMAVLINK_SOURCE_PATH
    REPO ArduPilot/pymavlink
    REF 19880422d451de4daba3fd96781076afb1cb889c
    SHA512 a3d744f64d15529122985ea941f39092a566858ed8747fb77c747da94b86e8bd73255f291398e7f2d382ad4a19453034f8aab4907f446d1695e54bb6858211b7
    HEAD_REF master
)
file(REMOVE_RECURSE "${SOURCE_PATH}/pymavlink")
file(RENAME "${PYMAVLINK_SOURCE_PATH}" "${SOURCE_PATH}/pymavlink")

vcpkg_find_acquire_program(PYTHON3)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DMAVLINK_DIALECT=all
        -DMAVLINK_ENABLE_CXX=OFF
        "-DPython_EXECUTABLE=${PYTHON3}"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/MAVLink)

# Generating a dialect also rewrites the dialects it includes, each shared enum merged into one
# of their headers. Regenerate each dialect after "all" and before the dialects it includes, so
# that every dialect's mavlink.h can be included on its own.
foreach(dialect IN ITEMS
    test storm32 ardupilotmega csAirLink uAvionix cubepilot icarous loweheiser paparazzi ASLUAV
    python_array_test AVSSUAS marsh stemstudios development common standard minimal
)
    vcpkg_execute_required_process(
        COMMAND "${PYTHON3}" -m pymavlink.tools.mavgen --no-validate --lang=C --wire-protocol=2.0
            --output "${CURRENT_PACKAGES_DIR}/include/mavlink" "message_definitions/v1.0/${dialect}.xml"
        WORKING_DIRECTORY "${SOURCE_PATH}"
        LOGNAME "mavgen-${dialect}-${TARGET_TRIPLET}"
    )
endforeach()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")

file(INSTALL "${SOURCE_PATH}/message_definitions/v1.0" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}/message_definitions")

file(READ "${CURRENT_PACKAGES_DIR}/include/mavlink/mavlink_sha256.h" sha256_notice)
string(REGEX MATCH " [*] Copyright.*" sha256_notice "${sha256_notice}")
string(REGEX REPLACE "[*]/.*" "" sha256_notice "${sha256_notice}")
if(NOT sha256_notice)
    message(FATAL_ERROR "Could not find the copyright notice in mavlink_sha256.h")
endif()
file(WRITE "${CURRENT_BUILDTREES_DIR}/mavlink_sha256.h" "${sha256_notice}")

vcpkg_install_copyright(FILE_LIST
    "${SOURCE_PATH}/COPYING"
    "${SOURCE_PATH}/pymavlink/COPYING"
    "${CURRENT_BUILDTREES_DIR}/mavlink_sha256.h"
)
