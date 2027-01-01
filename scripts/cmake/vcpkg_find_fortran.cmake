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
                PACKAGES mingw-w64-i686-gcc-fortran mingw-w64-i686-libgomp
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
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-fortran-15.2.0-8-any.pkg.tar.zst"
        SHA512 141bb2f0a71b636ea21839396f430015f06a387bf86ff6c001699487fa07e369120ff7ad81448dff8a4ca362b4e6740d2d7ae39347614245ef5546e8506a6463
        PROVIDES mingw-w64-i686-fc
        DEPS mingw-w64-i686-gcc mingw-w64-i686-gcc-libgfortran mingw-w64-i686-gcc-libs mingw-w64-i686-gmp mingw-w64-i686-isl mingw-w64-i686-libwinpthread mingw-w64-i686-mpc mingw-w64-i686-mpfr mingw-w64-i686-zlib mingw-w64-i686-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-binutils-2.47-6-any.pkg.tar.zst"
        SHA512 1ac4645198c402163b1a1c2a81963acabe19360be3fc58dee6236ae3902452583d648e395fbf48bd1a84304a5b7a7dbe2b60717a21f8b7c7eed0984c80b92314
        DEPS mingw-w64-i686-gettext-runtime mingw-w64-i686-zlib mingw-w64-i686-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-cc-libs-16.2.0-9-any.pkg.tar.zst"
        SHA512 8e2e6cd25dbbf14364a2ee8bb45ea22b0154f4849add2046be6ce8c2b3b91e893e03c2adc8b4678020f628b4b072b2f6d4953d8bcb68bc1c2625397d734e4c2e
        DEPS mingw-w64-i686-libgcc mingw-w64-i686-libstdc++
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-crt-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 2898d17a2aedcb09b3ee35f66595061d10dc7a160de5066256dac515fbedbed37958fdbcd66a7c5a3de4b9ac76af25677fd3be45eeff1344b88440f04ce60e87
        PROVIDES mingw-w64-i686-crt-git
        DEPS mingw-w64-i686-headers
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-16.2.0-9-any.pkg.tar.zst"
        SHA512 9de1e6cf74cfd8a5e74d4744202063fbae5fb952567ce820aef6e80f2e00d3d1f9a95e1d4736389ea63f9376b78e70081faa7c7782702aa260f2bacb02a00018
        PROVIDES mingw-w64-i686-cc
        DEPS mingw-w64-i686-binutils mingw-w64-i686-crt mingw-w64-i686-gmp mingw-w64-i686-headers mingw-w64-i686-isl mingw-w64-i686-libgcc mingw-w64-i686-libstdc++ mingw-w64-i686-mpc mingw-w64-i686-mpfr mingw-w64-i686-windows-default-manifest mingw-w64-i686-winpthreads mingw-w64-i686-zlib mingw-w64-i686-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-libgfortran-15.2.0-8-any.pkg.tar.zst"
        SHA512 3121c9d686940c2917e779eaeefa8c574eea3343f0c8a5cea130a12fe52ef52dede40df7fd1bce88fe12f7885342297c72f7185ca6d4f5fd8272087e1f113304
        PROVIDES mingw-w64-i686-fc-libs
        DEPS mingw-w64-i686-gcc-libs mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-libs-16.2.0-9-any.pkg.tar.zst"
        SHA512 467d70d1981bf11db42fb870d390c9071ed3cfd50dc5d690a8622d3d038f615d697e76f87204ca527abad9b91de222f503d8921ea08a3379637c19beed55b82e
        DEPS mingw-w64-i686-cc-libs mingw-w64-i686-libatomic mingw-w64-i686-libgomp mingw-w64-i686-libquadmath
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gettext-runtime-1.0-2-any.pkg.tar.zst"
        SHA512 12a5d282d99503185f3d4bfc6ac2d1362b783d413ed55226777f5185af80d54b3697444f73980a396287a631f92017195faa1ebf4fc61795cc7db7770a58ad3d
        DEPS mingw-w64-i686-cc-libs mingw-w64-i686-libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gmp-6.3.0-3-any.pkg.tar.zst"
        SHA512 eeabe45049c90be093b4b6baf5ab0ae532ff41849751b6b879fe2cf83915c49a425ab155066e04d929c9d0b6008970cd808e20941bce4983b2282c15df690c16
        DEPS mingw-w64-i686-cc-libs
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-headers-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 fcfb07014e98cdea47c86ed76fe4c34be9f144e639f87b9a1fed35e7bf14030ac1f0799a88eab243f570d21793b74789d4ad31f43768c6c84f55452f3b745aae
        PROVIDES mingw-w64-i686-headers-git
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-isl-0.28-2-any.pkg.tar.zst"
        SHA512 75422a4bd9aa6b5af6e465b657fb525c3e4ca3a0ad4a294271703be2ee1543c25350dda751c86768e77b1e3daf8e71c7b159f2d47cc1dcda19e8bebf5a65ba0f
        DEPS mingw-w64-i686-gmp
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libatomic-16.2.0-9-any.pkg.tar.zst"
        SHA512 ef3191c55923a9c926026bb500e46c753a313fd125e777a4f2d20536ebeeceeb49c17463ed53754d28d6504a518b74354e8684c5c7140c9a9f008f820caaa900
        DEPS mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libgcc-16.2.0-9-any.pkg.tar.zst"
        SHA512 feb7db87d243c145cb95b2d53032e823b795bbff0ebfa2aee7d5de903cd24372cdf43c576bb3d1c2fdec3afcf7aff317a76c45811b716b627bd6d3231f311584
        DEPS mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libgomp-16.2.0-9-any.pkg.tar.zst"
        SHA512 d3acbd1b7fa29a10f6f6be126447430ff8516737bab8f679c210c9ce7038759a82e6de7a7cc4bd0b08d4b8c904fba271b1fc2a773aaa045923b0afcee5dc7fcb
        PROVIDES mingw-w64-i686-omp
        DEPS mingw-w64-i686-libgcc mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libiconv-1.19.1-1-any.pkg.tar.zst"
        SHA512 661ee218e3cffbeaafdd64dee3be8e958011303432bd10c5bf01fff5bfe3a424458b3284832fa6f272bd006ce6e1c3605ff567590524b397ac28279bc6577e65
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libquadmath-16.2.0-9-any.pkg.tar.zst"
        SHA512 d3a36b9e60abf4eea46c50c8ad61ce8b55467259e819ef2a93e1cedd2dea1e87c1abf8eb2a7705f0020072af40f37a4a081e8289a6b7b9e7f488444e69dc746b
        DEPS mingw-w64-i686-libgcc
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libstdc++-16.2.0-9-any.pkg.tar.zst"
        SHA512 68369d8a29094fa2a4e62ae7ba34d2e19ec2052d349dc216a8840184cde1426b0a6bbb1ac72febeb529faa7721e0885004aa621cb5f10c691c9e152a87f2328d
        DEPS mingw-w64-i686-libgcc mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libwinpthread-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 3de65647e608bde8a7a1d1258cd1b07ddc4a10f62fc5db0b244c42726a3ff469114e8354812b2da10f8bffbb5f77a3c12c0f78929ea916251c7e2747df18424e
        PROVIDES mingw-w64-i686-libwinpthread-git
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-mpc-1.4.1-1-any.pkg.tar.zst"
        SHA512 1452015ec5181bfe60d4c5fa06892cd2d4d940ea706b26d1ce8b1aeb1d48eb8e72530a16a6cfa345ad35a3ca0d8d01e1a7cced4e4ec8c60261cd199b3d2c0636
        DEPS mingw-w64-i686-gmp mingw-w64-i686-mpfr
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-mpfr-4.2.2-5-any.pkg.tar.zst"
        SHA512 1e9768f4cdac4745a67ebe4a2c8ef6101e6a928433f63c6a4e804bcec2dd19c48bf37d9adacfbdb6fcc562cc0101153aaf9ca6666918684de20fb712d70abec3
        DEPS mingw-w64-i686-gmp mingw-w64-i686-libgcc
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-windows-default-manifest-20260815-2-any.pkg.tar.zst"
        SHA512 d8e81706b2770f9ce5c37f0a4950bf9f74947f25c64e5799cbb188f01ccbca713b870449688f60711514bb0a8dc22d22a5095dba272e0cc6a711e5724644da16
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-winpthreads-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 2d0fc2137c0504102d548ba644e4477f15562bf2455c9d2f53516b6668bb10ba5301e659623cab61c09bd5e09581e61537aba0aead764d8184e8c2af9cc5a17f
        PROVIDES mingw-w64-i686-winpthreads-git
        DEPS mingw-w64-i686-crt mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-zlib-1.4-4-any.pkg.tar.zst"
        SHA512 ea31bc0402ef47da536ce743682fc4d93d5dd6a02d53ff78ddbb0887f7ccd4608f5e60cab8ba67d6879a43f5a4a30508f68839aa6c3412b65b1595ae954625a8
        DEPS mingw-w64-i686-libgcc
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-zstd-1.6.0-1-any.pkg.tar.zst"
        SHA512 4eec646dd14e3a6d5f5064ed2bd5303b3e2455a2befc0f31d7d022055787412614a7c589a43db5db733d7be7e948849353fc5ebe9a211484bbe9e8abdcbac482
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
