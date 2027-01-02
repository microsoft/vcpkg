# Cest is header-only: one (release) configuration is enough.
set(VCPKG_BUILD_TYPE release)

vcpkg_from_github(
  OUT_SOURCE_PATH SOURCE_PATH
  REPO GuillaumeLaurin/Cest
  REF "v${VERSION}"
  SHA512 2950e63429e63d9689945b41ecb9d966e09b5b20130148c37d7c20330dcc49daecb6ba827202379205eed0b5d694b37b705be71abb1d7ca5eecee45afb9777f3
  HEAD_REF main
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
  FEATURES
    table CEST_WITH_TABULATE
)

vcpkg_cmake_configure(
  SOURCE_PATH "${SOURCE_PATH}"
  OPTIONS
    -DBUILD_TESTS:BOOL=OFF
    -DCEST_EXAMPLE:BOOL=OFF
    -DCEST_VCPKG:BOOL=ON
    -DCEST_PORT:STRING=${PORT}
    -DCMAKE_CXX_SCAN_FOR_MODULES:BOOL=OFF
    -DCMAKE_EXPORT_PACKAGE_REGISTRY:BOOL=OFF
    ${FEATURE_OPTIONS}
)

vcpkg_cmake_install()
# find_package(Cest) looks in share/cest: the CMake package goes there, the
# usage stays in share/${PORT}.
vcpkg_cmake_config_fixup(PACKAGE_NAME cest CONFIG_PATH "share/${PORT}")
file(INSTALL "${CURRENT_PACKAGES_DIR}/share/cest/usage"
  DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
file(REMOVE "${CURRENT_PACKAGES_DIR}/share/cest/usage")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
