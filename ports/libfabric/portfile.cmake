if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO ofiwg/libfabric
    REF v${VERSION}
    SHA512 4bbb7591ab671a80a100cdc39e1b2262d61052e114fe6684bd477e8a870ff5f596f1bc6ae0900b9d55914b547ed0bb99c97e0a3575983606b26e49af28e51022
    HEAD_REF main
    PATCHES
        disable-neuron.patch # https://github.com/ofiwg/libfabric/pull/13466
)

if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_msbuild_install(
        SOURCE_PATH "${SOURCE_PATH}"
        PROJECT_SUBPATH libfabric.vcxproj
        RELEASE_CONFIGURATION Release-v142
        DEBUG_CONFIGURATION Debug-v142
        OPTIONS
            "/p:SolutionDir=${SOURCE_PATH}"
        OPTIONS_RELEASE
            "/p:OutDir=${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel/out/"
        OPTIONS_DEBUG
            "/p:OutDir=${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-dbg/out/"
    )
    file(COPY "${SOURCE_PATH}/include/" DESTINATION "${CURRENT_PACKAGES_DIR}/include/libfabric")
    file(MAKE_DIRECTORY "${CURRENT_PACKAGES_DIR}/share/${PORT}")
    configure_file("${CMAKE_CURRENT_LIST_DIR}/usage-windows" "${CURRENT_PACKAGES_DIR}/share/${PORT}/usage" COPYONLY)

else()
    vcpkg_make_configure(
        SOURCE_PATH "${SOURCE_PATH}"
        AUTORECONF
        OPTIONS
            --disable-cxi
            --disable-efa
            --disable-kdreg2
            --disable-opx
            --disable-psm2
            --disable-psm3
            --disable-usnic
            --disable-verbs
            --disable-xpmem
            --with-cuda=no
            --with-dsa=no
            --with-gdrcopy=no
            --with-neuron=no
            --with-rocr=no
            --with-synapseai=no
            --with-uring=no
            --with-ze=no
    )
    vcpkg_make_install()
    vcpkg_fixup_pkgconfig()
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")
endif()

set(notices "")
foreach(source IN ITEMS src/fasthash.c include/uthash.h)
    file(READ "${SOURCE_PATH}/${source}" contents)
    string(SUBSTRING "${contents}" 0 2 comment_start)
    string(FIND "${contents}" "*/" comment_end)
    if(NOT comment_start STREQUAL "/*" OR comment_end EQUAL -1)
        message(FATAL_ERROR "Could not find the copyright notice at the start of ${source}")
    endif()
    math(EXPR comment_length "${comment_end} + 2")
    string(SUBSTRING "${contents}" 0 "${comment_length}" notice)
    if(notices)
        string(APPEND notices "\n\n")
    endif()
    string(APPEND notices "${source}:\n${notice}")
endforeach()

vcpkg_install_copyright(COMMENT "${notices}" FILE_LIST "${SOURCE_PATH}/COPYING")
