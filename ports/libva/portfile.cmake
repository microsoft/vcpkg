vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO intel/libva
    REF "${VERSION}"
    SHA512 368bca5a0d3f0989a51d663e20027f7ab7c705d6204ec54a65a1457236c5930fd816b3d7618078f3495d73e944341b71a48f0fbdca4d036de0a54cee77438515
    HEAD_REF master
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
    x11             WITH_X11
    wayland         WITH_WAYLAND
    glx             WITH_GLX
)

message(WARNING "You will need to install libdrm dependencies to use this port:\nsudo apt install libdrm-dev\n")

if ("x11" IN_LIST FEATURES)
    message(WARNING "You will need to install Xorg dependencies to use feature x11:\nsudo apt install libx11-dev libxext-dev libxfixes-dev libx11-xcb-dev libxcb-dri3-dev\n")
endif()
if ("wayland" IN_LIST FEATURES)
    message(WARNING "You will need to install Wayland dependencies to use feature wayland:\nsudo apt install libwayland-dev\n")
endif()
if ("glx" IN_LIST FEATURES)
    message(WARNING "You will need to install GLX dependencies to use feature glx:\nsudo apt install libglu1-mesa-dev\n")
endif()
if(WITH_X11)
    list(APPEND options -Dwith_x11=yes)
else()
    list(APPEND options -Dwith_x11=no)
endif()

if(WITH_WAYLAND)
    list(APPEND options -Dwith_wayland=yes)
else()
    list(APPEND options -Dwith_wayland=no)
endif()

if(WITH_GLX)
    list(APPEND options -Dwith_glx=yes)
else()
    list(APPEND options -Dwith_glx=no)
endif()

if(VCPKG_TARGET_ARCHITECTURE STREQUAL "x64")
    set(libva_driverdir "/usr/lib/x86_64-linux-gnu/dri:/usr/lib64/dri:/usr/lib/dri")
elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "x86")
    set(libva_driverdir "/usr/lib/i386-linux-gnu/dri:/usr/lib32/dri:/usr/lib/dri")
elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm64")
    set(libva_driverdir "/usr/lib/aarch64-linux-gnu/dri:/usr/lib64/dri:/usr/lib/dri")
elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm")
    set(libva_driverdir "/usr/lib/arm-linux-gnueabihf/dri:/usr/lib/dri")
elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "s390x")
    set(libva_driverdir "/usr/lib/s390x-linux-gnu/dri:/usr/lib64/dri:/usr/lib/dri")
elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "ppc64le")
    set(libva_driverdir "/usr/lib/powerpc64le-linux-gnu/dri:/usr/lib64/dri:/usr/lib/dri")
elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "riscv64")
    set(libva_driverdir "/usr/lib/riscv64-linux-gnu/dri:/usr/lib64/dri:/usr/lib/dri")
elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "loongarch64")
    set(libva_driverdir "/usr/lib/loongarch64-linux-gnu/dri:/usr/lib64/dri:/usr/lib/dri")
else()
    set(libva_driverdir "/usr/lib64/dri:/usr/lib/dri")
endif()
list(APPEND options "-Ddriverdir=${libva_driverdir}")

vcpkg_configure_meson(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS ${options}
)

vcpkg_install_meson()
vcpkg_fixup_pkgconfig()
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
