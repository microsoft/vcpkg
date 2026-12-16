vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO michaelrsweet/mxml
    REF "v${VERSION}"
    SHA512 626f5dc676c6751b5de2e3363392d411379c4182fea4d0bf6522418016a1a667445d91bed84219af57e2c2989f5c5c4ba5b7fcb6f948b649e732b48b8f221fb6

    HEAD_REF master
)

if(VCPKG_TARGET_IS_WINDOWS AND NOT VCPKG_TARGET_IS_MINGW)
    # Force Z7 debug information format for MSVC builds
    vcpkg_replace_string("${SOURCE_PATH}/vcnet/mxml4.vcxproj"
      "<DebugInformationFormat>ProgramDatabase</DebugInformationFormat>"
      "<DebugInformationFormat>OldStyle</DebugInformationFormat>"
    )
    vcpkg_replace_string("${SOURCE_PATH}/vcnet/mxml4.vcxproj"
      "<DebugInformationFormat>EditAndContinue</DebugInformationFormat>"
      "<DebugInformationFormat>OldStyle</DebugInformationFormat>"
    )
    vcpkg_replace_string("${SOURCE_PATH}/vcnet/mxml4.vcxproj"
        "<MinimalRebuild>true</MinimalRebuild>"
        "<MinimalRebuild>false</MinimalRebuild>"
    )

    vcpkg_msbuild_install(
        SOURCE_PATH "${SOURCE_PATH}"
        PROJECT_SUBPATH "vcnet/mxml4.vcxproj"
        TARGET Build
    )
    file(INSTALL "${SOURCE_PATH}/mxml.h" DESTINATION "${CURRENT_PACKAGES_DIR}/include")
else()
    vcpkg_make_configure(
        SOURCE_PATH "${SOURCE_PATH}"
        COPY_SOURCE
    )
    vcpkg_make_install()
    vcpkg_fixup_pkgconfig()
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
