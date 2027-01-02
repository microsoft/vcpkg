list(APPEND Z_VCPKG_ACQUIRE_MSYS_DECLARE_PACKAGE_COMMANDS "z_vcpkg_find_fortran_declare_msys_packages")

function(vcpkg_find_fortran out_var)
    if("${ARGC}" GREATER "1")
        message(WARNING "${CMAKE_CURRENT_FUNCTION} was passed extra args: ${ARGN}")
    endif()

    vcpkg_list(SET additional_cmake_args)

    set(CMAKE_BINARY_DIR "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}")
    set(CMAKE_CURRENT_BINARY_DIR "${CMAKE_BINARY_DIR}")
    set(CMAKE_PLATFORM_INFO_DIR "${CMAKE_BINARY_DIR}/Platform")
    macro(z_vcpkg_warn_ambiguous_system_variables)
    # CMakeDetermineFortranCompiler is for project mode.
    endmacro()

    if(VCPKG_PROVIDED_FORTRAN)
        message(STATUS "Using MinGW gfortran; set VCPKG_PROVIDED_FORTRAN=OFF if supplying Fortran from your toolchain")
        if("${VCPKG_TARGET_ARCHITECTURE}" STREQUAL "x86")
            set(mingw_path mingw32)
            set(machine_flag -m32)
            vcpkg_acquire_msys(msys_root
                NO_DEFAULT_PACKAGES
                Z_DECLARE_EXTRA_PACKAGES_COMMAND "z_vcpkg_find_fortran_msys_declare_packages"
                PACKAGES mingw-w64-i686-gcc-fortran
            )
        elseif("${VCPKG_TARGET_ARCHITECTURE}" STREQUAL "x64")
            set(mingw_path mingw64)
            set(machine_flag -m64)
            vcpkg_acquire_msys(msys_root
                NO_DEFAULT_PACKAGES
                Z_DECLARE_EXTRA_PACKAGES_COMMAND "z_vcpkg_find_fortran_msys_declare_packages"
                PACKAGES mingw-w64-x86_64-gcc-fortran mingw-w64-x86_64-libgomp
            )
        else()
            message(FATAL_ERROR "Unknown architecture '${VCPKG_TARGET_ARCHITECTURE}' for MinGW Fortran build!")
        endif()

        set(mingw_bin "${msys_root}/${mingw_path}/bin")
        vcpkg_add_to_path(PREPEND "${mingw_bin}")
        vcpkg_list(APPEND additional_cmake_args
            -DCMAKE_GNUtoMS=ON
            "-DCMAKE_Fortran_COMPILER=${mingw_bin}/gfortran.exe"
            "-DCMAKE_C_COMPILER=${mingw_bin}/gcc.exe"
            "-DCMAKE_Fortran_FLAGS_INIT:STRING= -mabi=ms ${machine_flag} ${VCPKG_Fortran_FLAGS}")

        # This is for private use by vcpkg-gfortran
        set(vcpkg_find_fortran_MSYS_ROOT "${msys_root}" PARENT_SCOPE)
        set(VCPKG_USE_INTERNAL_Fortran TRUE PARENT_SCOPE)
        set(VCPKG_POLICY_SKIP_DUMPBIN_CHECKS enabled PARENT_SCOPE)
        set(VCPKG_CHAINLOAD_TOOLCHAIN_FILE "${SCRIPTS}/toolchains/mingw.cmake" PARENT_SCOPE) # Switching to MinGW toolchain for Fortran
        if(VCPKG_CRT_LINKAGE STREQUAL "static")
            set(VCPKG_CRT_LINKAGE dynamic PARENT_SCOPE)
            message(STATUS "VCPKG_CRT_LINKAGE linkage for ${PORT} using vcpkg's internal gfortran cannot be static due to linking against MinGW libraries. Forcing dynamic CRT linkage")
        endif()
        if(VCPKG_LIBRARY_LINKAGE STREQUAL "static")
            set(VCPKG_LIBRARY_LINKAGE dynamic PARENT_SCOPE)
            message(STATUS "VCPKG_LIBRARY_LINKAGE linkage for ${PORT} using vcpkg's internal gfortran cannot be static due to linking against MinGW libraries. Forcing dynamic library linkage")
        endif()
    elseif(CMAKE_HOST_WIN32)
        message(STATUS "Deferring Fortran compiler selection to the triplet toolchain.")
    else()
        include(CMakeDetermineFortranCompiler)
        if(NOT CMAKE_Fortran_COMPILER)
            message(FATAL_ERROR "Unable to find a Fortran compiler using 'CMakeDetermineFortranCompiler'. Please install one (e.g. gfortran) and make it available on the PATH!")
        endif()
    endif()
    set("${out_var}" "${additional_cmake_args}" PARENT_SCOPE)
endfunction()

macro(z_vcpkg_find_fortran_msys_declare_packages)
    # primary package for x86
    # MSYS2 no longer publishes x86 Fortran. Keep its GCC and runtime packages
    # at the matching version so the compiler can still locate libgcc.
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-binutils-2.47-3-any.pkg.tar.zst"
        SHA512 144fa4460b001b4fd0d0a05ba64f3c3af1f6fc9cb77459ea2ddb78dddbbcdc10552d7cce138c6db73eca85d98072f8d75e1b803d6b28a43d6e73a2bfec2d32ed
        DEPS mingw-w64-i686-gettext-runtime mingw-w64-i686-libwinpthread mingw-w64-i686-zlib mingw-w64-i686-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-crt-14.0.0.r426.g4564ee4b5-1-any.pkg.tar.zst"
        SHA512 74588735b3a80fef61872bf5bb8479dda38dd83aab98fb7f5366d5ad9bd9e7de6af2d7af9d3c2cdb9cc985aa14727e0cbf19c82c89a7efc25b8350f124b21bff
        PROVIDES mingw-w64-i686-crt-git
        DEPS mingw-w64-i686-headers
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-15.2.0-8-any.pkg.tar.zst"
        SHA512 16cfbe9cb6dfa41ca5848b8922d7f1beec09ceb70eb1477a534c19f9b6c8be38b85aa81b13b4d681e3c439e28e4e21de7caa866238549e175c8b076a61fd37ae
        PROVIDES mingw-w64-i686-gcc-base mingw-w64-i686-cc
        DEPS mingw-w64-i686-binutils mingw-w64-i686-crt mingw-w64-i686-gcc-libs mingw-w64-i686-gmp mingw-w64-i686-headers mingw-w64-i686-isl mingw-w64-i686-mpc mingw-w64-i686-mpfr mingw-w64-i686-windows-default-manifest mingw-w64-i686-winpthreads mingw-w64-i686-zlib mingw-w64-i686-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-fortran-15.2.0-8-any.pkg.tar.zst"
        SHA512 141bb2f0a71b636ea21839396f430015f06a387bf86ff6c001699487fa07e369120ff7ad81448dff8a4ca362b4e6740d2d7ae39347614245ef5546e8506a6463
        PROVIDES mingw-w64-i686-fc
        DEPS mingw-w64-i686-gcc mingw-w64-i686-gcc-libgfortran mingw-w64-i686-gcc-libs mingw-w64-i686-gmp mingw-w64-i686-isl mingw-w64-i686-libwinpthread mingw-w64-i686-mpc mingw-w64-i686-mpfr mingw-w64-i686-zlib mingw-w64-i686-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-libgfortran-15.2.0-8-any.pkg.tar.zst"
        SHA512 3121c9d686940c2917e779eaeefa8c574eea3343f0c8a5cea130a12fe52ef52dede40df7fd1bce88fe12f7885342297c72f7185ca6d4f5fd8272087e1f113304
        PROVIDES mingw-w64-i686-fc-libs
        DEPS mingw-w64-i686-gcc-libs mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-libs-15.2.0-8-any.pkg.tar.zst"
        SHA512 a6227c930baef588fc07f20aa154387d629a47a62d754d0cbfd3857e76ec3c35acc0cde2f581d26089d68b0ac4a5361c7281541e0498492cb4360f0d1aa3f69d
        PROVIDES mingw-w64-i686-omp mingw-w64-i686-cc-libs
        DEPS mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gettext-runtime-1.0-1-any.pkg.tar.zst"
        SHA512 ec2f4abaab2aa7994a974af5fdfa24aa7de81424a2ed19cbf4f3d0004b8fce5f23d498ed78c481c6f37792e75e6937c25835a9f9c2b6e4043f6dc908f5c72ca3
        DEPS mingw-w64-i686-cc-libs mingw-w64-i686-libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gmp-6.3.0-2-any.pkg.tar.zst"
        SHA512 4a9e0ace05ea441fe6cd69b1b1af4c29e35727069ab1f22d0da7febc7aaba219502b5b4dea8b1aa070cb2c8b731da112429c3339fd03fe77828d9fa262b4a818
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-headers-14.0.0.r426.g4564ee4b5-1-any.pkg.tar.zst"
        SHA512 8e6afb7f3accb8e557bc4c736d54be83d489c86eadb494d36a59392f49935ca29bb5216aef577ed1cdf9455a2a7e916d73bb490427d9d0ff086b9252b7e10254
        PROVIDES mingw-w64-i686-headers-git
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-isl-0.28-1-any.pkg.tar.zst"
        SHA512 4af35d0b29b78bca9b7059eaedad0e5a131b0b6f8c7a6507b58a6de1caff56ebe4c67ebfae232bd284cd877be0a1572a2dce3e1e6f1fb6a39ef5fd74115d75f0
        DEPS mingw-w64-i686-gmp
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libiconv-1.19-1-any.pkg.tar.zst"
        SHA512 5adbd5fca1c4f22a54763b3fc8d8fa2a6348c43051433d5d05f1788ad15625ebd979d7289e76e96813ee710f3a39ccd56125e9d6e1bba406344cedaa18241d20
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libwinpthread-14.0.0.r426.g4564ee4b5-1-any.pkg.tar.zst"
        SHA512 9fd2c9e60f3af58849df987cb7e2d6ad376fedf19e33cf180ad27f86719adc359cbb4a5fb53cab5a60d73a74e7fa22f39ccde978868cda13be402d1f0868be4d
        PROVIDES mingw-w64-i686-libwinpthread-git
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-mpc-1.4.1-1-any.pkg.tar.zst"
        SHA512 1452015ec5181bfe60d4c5fa06892cd2d4d940ea706b26d1ce8b1aeb1d48eb8e72530a16a6cfa345ad35a3ca0d8d01e1a7cced4e4ec8c60261cd199b3d2c0636
        DEPS mingw-w64-i686-gmp mingw-w64-i686-mpfr
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-mpfr-4.2.2-3-any.pkg.tar.zst"
        SHA512 74b3593a3e7dd583515b37e6fe8f0b97f1346d4bbeda78fb2c968b177b50ae3efad932d93804909c4a9dc45cf13eb18f475a5e2dca1e8dbc9be434c39318d424
        DEPS mingw-w64-i686-cc-libs mingw-w64-i686-gmp
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-windows-default-manifest-20260815-1-any.pkg.tar.zst"
        SHA512 aa91e3e6869d42de8561f61412a06c8921bd9474e7b12664d4257d95b5be31a9b29e8ef4bb43f1ef4a3e5ecbb9f7dd2a9f32a653be0734b982aa811de175c879
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-winpthreads-14.0.0.r426.g4564ee4b5-1-any.pkg.tar.zst"
        SHA512 9278376c3abcad62fff33e32b6440ccdd1581307adade07ecd98a8fa9027f1338019abf1bfe209ba65cc5fdabbcfdfe94c9baabcc04f54e9ed7ace813962019f
        PROVIDES mingw-w64-i686-winpthreads-git
        DEPS mingw-w64-i686-crt mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-zlib-1.3.2-2-any.pkg.tar.zst"
        SHA512 a132d1deec9af8933736d0f2322c9f3826053f74b96385c1ea652f9163febf85f44b27bb33e67845d5722e5b40650496d512e57a1d322a6a7ce7faa341940cf8
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-zstd-1.5.7-2-any.pkg.tar.zst"
        SHA512 303d80ec36a8c4c2b2fc05e33b4c643a869d8fd2709304ea8b8268b492ad3d797e36ed8c0fd33febc007544cc7607f7d435c2d4a3dfebfe313f718312e2fcc19
        DEPS mingw-w64-i686-cc-libs
    )

    # primary package for x64
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-gcc-fortran-16.2.0-7-any.pkg.tar.zst"
        SHA512 0805bb5e9fa1246eadaadfec33206299819ea85afe4cafbb08749d50fdf615e96b5e3399aa30aad584d8295e30971a8a343310dcc70393c790e6ecc3f82352b7
        PROVIDES mingw-w64-x86_64-fc
        DEPS mingw-w64-x86_64-gcc mingw-w64-x86_64-gmp mingw-w64-x86_64-isl mingw-w64-x86_64-libgfortran mingw-w64-x86_64-libwinpthread mingw-w64-x86_64-mpc mingw-w64-x86_64-mpfr mingw-w64-x86_64-zlib mingw-w64-x86_64-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-binutils-2.47-6-any.pkg.tar.zst"
        SHA512 9856138733b5ffdefff8d2133405b85494f26e435a19c8d46be11be051fbe52e0c2cf6aea4757d464ed2addbdd10b0c8f5a71576933bf3c2015d3dcc52531988
        DEPS mingw-w64-x86_64-gettext-runtime mingw-w64-x86_64-zlib mingw-w64-x86_64-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-crt-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 21f72a77d5a934389d677297c8e4068fc099f9013b77433a4c57cb7b67122871d30d5fdd1d0f5d742c44e4608b99160b8503c3dc10c4e5d49ac4e2a932931678
        PROVIDES mingw-w64-x86_64-crt-git
        DEPS mingw-w64-x86_64-headers
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-gcc-16.2.0-9-any.pkg.tar.zst"
        SHA512 b312b1769621cc696590456fd50b148353cc1b171ba14fa6d5bd875bd66e43b6d5ee1489c3c08eb0cb04bc198e03fac90611916f7bda2bd63784bc41861684e8
        PROVIDES mingw-w64-x86_64-cc
        DEPS mingw-w64-x86_64-binutils mingw-w64-x86_64-crt mingw-w64-x86_64-gmp mingw-w64-x86_64-headers mingw-w64-x86_64-isl mingw-w64-x86_64-libgcc mingw-w64-x86_64-libstdc++ mingw-w64-x86_64-mpc mingw-w64-x86_64-mpfr mingw-w64-x86_64-windows-default-manifest mingw-w64-x86_64-winpthreads mingw-w64-x86_64-zlib mingw-w64-x86_64-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-headers-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 d79ecdfb1dc83f6f4a1cb19dc0d1a69e143930cc41b9f7d5b989fd33e243f800f0041ef6d473ef73ff5cfaa3b3b233ab1a2b6846f17e282d7601cfecfd0de29c
        PROVIDES mingw-w64-x86_64-headers-git
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-isl-0.28-2-any.pkg.tar.zst"
        SHA512 63fce768cc4c0173f72950c8e4bbd49ac05963ab7eeaf31631d2f5ca91d7efde59cebfeccff6ffd195b54676c039e9abae81c0b826a597e793f6e2b8bd5ff05b
        DEPS mingw-w64-x86_64-gmp
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-windows-default-manifest-20260815-2-any.pkg.tar.zst"
        SHA512 0aead1f2d07d62362cc0d557953983854cdf12c3718de65747f3a509d13d8edb3cfbfc81b92bc15fdc718a5abcea182542a482635ae3174e32cfaa31cf71802e
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw64/mingw-w64-x86_64-winpthreads-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 0585749dccd42d776447e032d76b94d88bfbf83004ba4fe6bd27942ce0d8fc09dcbf68863e11a2d85dcd1dc5282634ddc7133a87fc1dab318453dd816981371a
        PROVIDES mingw-w64-x86_64-winpthreads-git
        DEPS mingw-w64-x86_64-crt mingw-w64-x86_64-libwinpthread
    )
endmacro()
