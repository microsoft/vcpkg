set(VCPKG_BUILD_TYPE release)  # header-only

vcpkg_from_github(
	OUT_SOURCE_PATH SOURCE_PATH
	REPO Signalsmith-Audio/linear
	REF "${VERSION}"
	SHA512 c2c0f903a90f596f38279ebd07823237326b13da4db32be37852df4da4e01142769f1bc821de28ea2c4465527877370c3ae62362eca248482f2c67db62857004
	HEAD_REF main
	PATCHES
		fix-standalone-approx-header.patch # https://github.com/Signalsmith-Audio/linear/pull/7
)

# Install the real headers instead of the include/ forwarders, preserving platform includes.
file(GLOB SIGNALSMITH_LINEAR_HEADERS "${SOURCE_PATH}/*.h")
file(INSTALL ${SIGNALSMITH_LINEAR_HEADERS} DESTINATION "${CURRENT_PACKAGES_DIR}/include/signalsmith-linear")
file(INSTALL "${SOURCE_PATH}/platform/" DESTINATION "${CURRENT_PACKAGES_DIR}/include/signalsmith-linear/platform" FILES_MATCHING PATTERN "*.h")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
