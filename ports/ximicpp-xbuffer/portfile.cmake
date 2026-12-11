# Header-only. The release source archive is used rather than the GitHub tag archive: it is the
# artifact the project signs off on (SHA256SUMS on the release page), and it builds offline.
# The installed headers need nothing beyond the standard library: with a reflection compiler
# (C++26) they also use <meta>. The project's own C++26 tests and tools use pinned Boost and
# TypeLayout headers; the port builds with XBUFFER_CXX_STANDARD=20 and installs neither.
set(VCPKG_BUILD_TYPE release)

vcpkg_download_distfile(ARCHIVE
    URLS "https://github.com/ximicpp/XBuffer/releases/download/v${VERSION}/xbuffer-${VERSION}.tar.gz"
    FILENAME "xbuffer-${VERSION}.tar.gz"
    SHA512 3b3a7300956913c9b66c734fc81aee7703a039b5001ed4082c9c0904618fe3d0e406402c4472fed9ca9736a9b095452acf49437287f93157f6c1ecdca16d0a5d
)
vcpkg_extract_source_archive(SOURCE_PATH ARCHIVE "${ARCHIVE}")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DXBUFFER_CXX_STANDARD=20
        -DXBUFFER_INSTALL=ON
        -DXBUFFER_BUILD_TESTS=OFF
        -DXBUFFER_BUILD_TOOLS=OFF
        -DXBUFFER_BUILD_EXAMPLES=OFF
        "-DCMAKE_INSTALL_DATADIR=share/XBuffer"
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME XBuffer CONFIG_PATH lib/cmake/XBuffer)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/lib")
# The project also installs its changelog, compatibility notes and a copy of the license under
# share/XBuffer/XBuffer; vcpkg keeps the license as share/ximicpp-xbuffer/copyright, and nothing reads the rest.
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/share/XBuffer/XBuffer")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
