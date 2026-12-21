vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO BehaviorTree/BehaviorTree.CPP
    REF "${VERSION}"
    SHA512 33f8d44e283469ae1a66595cfe0fea0fda803f7c4c1816d864c774a33e3dfe74b4dd34292c7830970f266ed09d3c80fd1972382d14ace9ba7816bfe5a42503ca
    HEAD_REF master
    PATCHES
        remove-source-charset.diff # because vcpkg's default toolchain uses /utf-8 which is incompatible with /source-charset
        fix-dependencies.patch
        use-system-dependencies.patch
		warning_as_error.patch # Maintainer rejected an option for this: https://github.com/BehaviorTree/BehaviorTree.CPP/pull/1293
)

# Set BTCPP_SHARED_LIBS based on VCPKG_LIBRARY_LINKAGE
string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "dynamic" BTCPP_SHARED_LIBS)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        groot BTCPP_GROOT_INTERFACE
        sqlite BTCPP_SQLITE_LOGGING
)

if("groot" IN_LIST FEATURES)
    # Avoid shadowing zeromq's vcpkg CMake wrapper during cppzmq's dependency lookup.
    file(REMOVE "${SOURCE_PATH}/cmake/FindZeroMQ.cmake")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DCMAKE_DISABLE_FIND_PACKAGE_ament_cmake=1
        -DBTCPP_EXAMPLES=OFF
        -DBUILD_TESTING=OFF
        -DBTCPP_BUILD_TOOLS=OFF
        -DBTCPP_SHARED_LIBS=${BTCPP_SHARED_LIBS}
        -DUSE_VENDORED_CPPZMQ=OFF
        -DUSE_VENDORED_FLATBUFFERS=OFF
        -DUSE_VENDORED_JSON=OFF
        -DUSE_VENDORED_MAGIC_ENUM=OFF
        -DUSE_VENDORED_MINITRACE=OFF
        -DUSE_VENDORED_TINYXML2=OFF
        ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/behaviortree_cpp PACKAGE_NAME behaviortree_cpp)
vcpkg_copy_pdbs()

vcpkg_install_copyright(
    COMMENT [[
The installed headers contain embedded copies of the following libraries:
- linb::any and expected-lite, licensed under BSL-1.0. Copyright notices are retained in the headers; see https://www.boost.org/LICENSE_1_0.txt.
]]
    FILE_LIST
        "${SOURCE_PATH}/LICENSE"
        "${SOURCE_PATH}/3rdparty/minicoro/LICENSE"
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
