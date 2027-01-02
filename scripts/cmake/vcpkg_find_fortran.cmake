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
    # MSYS2 no longer publishes x86 Fortran. Keep all mingw-w64-i686-gcc* at
    # the last version of mingw-w64-i686-gcc-fortran and all other packages at
    # the versions reported as "installed" in mingw-w64-i686-gcc*'s .BUILDINFO.
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-binutils-2.45.1-1-any.pkg.tar.zst"
        SHA512 fc936475811f6367f76c41fcc64ee0658e4087d96f6202284346c070bfd57d870c40fa22457a7f395927b5fa44cb54ae1bc4a9535cb5d41914f51f67264b9e15
        DEPS mingw-w64-i686-gettext-runtime mingw-w64-i686-libwinpthread mingw-w64-i686-zlib mingw-w64-i686-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-crt-13.0.0.r391.g848cce552-1-any.pkg.tar.zst"
        SHA512 2cc57391e5de42f4eb316007fb67de7b992daa519852e31bbfc33e841676680a56c1f19b5ac83cde35424e47dfe5c7552369a11238b46cbd9717f69f040d6c74
        PROVIDES mingw-w64-i686-crt-git
        DEPS mingw-w64-i686-headers
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-15.2.0-9-any.pkg.tar.zst"
        SHA512 ddc2ab34d924e08343f3500ac24e9ff44c67795981f61735c1be922985585f73f1a36625bae8d04b74c500a20a291ea667b41b7b4be88ab8ea886df38df01b30
        PROVIDES mingw-w64-i686-gcc-base mingw-w64-i686-cc
        DEPS mingw-w64-i686-binutils mingw-w64-i686-crt mingw-w64-i686-gcc-libs mingw-w64-i686-gmp mingw-w64-i686-headers mingw-w64-i686-isl mingw-w64-i686-mpc mingw-w64-i686-mpfr mingw-w64-i686-windows-default-manifest mingw-w64-i686-winpthreads mingw-w64-i686-zlib mingw-w64-i686-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        # Last version
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst"
        SHA512 594df3fe4dcfd5b5407dff65b2df716c333cf2a46f2a6d85f16d41133a291cc138b0fa48005550f0a09c42c6bb106b3ca1ff781417fd98cd474882a2af791deb
        PROVIDES mingw-w64-i686-fc
        DEPS mingw-w64-i686-gcc mingw-w64-i686-gcc-libgfortran mingw-w64-i686-gcc-libs mingw-w64-i686-gmp mingw-w64-i686-isl mingw-w64-i686-libwinpthread mingw-w64-i686-mpc mingw-w64-i686-mpfr mingw-w64-i686-zlib mingw-w64-i686-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-libgfortran-15.2.0-9-any.pkg.tar.zst"
        SHA512 008f9746c9e48e8232c07b4da6a796a7f5e1aa5c0e629c9dea7d574e5af0583fb81488cab3f1f394e7a521a74208799d2b76c73301a1fced136474c0dd5ed4c9
        PROVIDES mingw-w64-i686-fc-libs
        DEPS mingw-w64-i686-gcc-libs mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gcc-libs-15.2.0-9-any.pkg.tar.zst"
        SHA512 13ac324dde4e944089457f1d63fd1561c5fbcd1bf293ae486c9839f33fd63adb526964a077b81f2d13ae819637f79a5fd03e3ce09341376daeb3a438e9775cd5
        PROVIDES mingw-w64-i686-omp mingw-w64-i686-cc-libs
        DEPS mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gettext-runtime-0.26-2-any.pkg.tar.zst"
        SHA512 39f3a292eaca8285d42d68585cd039d048bc61773c4bc49630a214358f5bb34da0346afb07680274bdb35882ce4c36b9e9398524745f464405c94a8076ef6fa1
        DEPS mingw-w64-i686-cc-libs mingw-w64-i686-libiconv
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-gmp-6.3.0-2-any.pkg.tar.zst"
        SHA512 4a9e0ace05ea441fe6cd69b1b1af4c29e35727069ab1f22d0da7febc7aaba219502b5b4dea8b1aa070cb2c8b731da112429c3339fd03fe77828d9fa262b4a818
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-headers-13.0.0.r391.g848cce552-1-any.pkg.tar.zst"
        SHA512 ce84caa2807ffd715836e9ceb930ce5ddc5f45c5c2593a40efa9de18f085284919e4b49a92a452dfe66689995d39cefb7f57afc81914aa3d26827dc8c03196fb
        PROVIDES mingw-w64-i686-headers-git
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-isl-0.27-1-any.pkg.tar.zst"
        SHA512 070e87552aa0ce77bb9db3b6104c7a3b0d9b5f3515dffc5d03d586693661a9c4681d54ffa6209203bdd568cf111ecae2b26df7472cf40144d6537d655d01b178
        DEPS mingw-w64-i686-gmp
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libiconv-1.18-1-any.pkg.tar.zst"
        SHA512 c45f62552dd57e53b80b2aa541322586255c11846be92ee8554f0c336b9d3f93382cefab613ff3ba61b4cff30a3beb91ccb1f472d89470c4399de81515c52c95
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-libwinpthread-13.0.0.r391.g848cce552-1-any.pkg.tar.zst"
        SHA512 b6d73cf15d72ef83faaa61250eaab34cd0fffdc510cdb192c3e657fa37bd08d417cd58dffc20a0a875019cbab977a0a9bc27ce65a8964506a722ebaff22725d9
        PROVIDES mingw-w64-i686-libwinpthread-git
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-mpc-1.3.1-2-any.pkg.tar.zst"
        SHA512 936acdedea20b9892f90ebdb0b75250d1ed3d65487316ee986b8672683b01d4e1f2922387f18ea8d6befb71bf273995d4940ff55b645d07996c98bd50c9382ae
        DEPS mingw-w64-i686-gmp mingw-w64-i686-mpfr
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-mpfr-4.2.2-1-any.pkg.tar.zst"
        SHA512 002964eaa63ee3f602c580cedb995564ffd45f2468088af4b7f2096e0da96b2537a377054c60d9550689a66fbe58eb476db581db6935a44685b5c5c097915323
        DEPS mingw-w64-i686-gcc-libs mingw-w64-i686-gmp
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-windows-default-manifest-6.4-4-any.pkg.tar.zst"
        SHA512 103f8437e13fb2a839c5eb89f49f5888c71f7934771cf3b2dcca46d520277fe7f7d4841c9d415b454a6a581c6d1f806d6be7f614027df0484f2642ef2563e889
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-winpthreads-13.0.0.r391.g848cce552-1-any.pkg.tar.zst"
        SHA512 67b2fae41bdf80beee53e4ea87fecf689a5f50b934c207ebcb11f309c671d46dc0b08bce872659468e24780894f751c7694e747542247ee46d7258e629778a0a
        PROVIDES mingw-w64-i686-winpthreads-git
        DEPS mingw-w64-i686-crt mingw-w64-i686-libwinpthread
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-zlib-1.3.1-1-any.pkg.tar.zst"
        SHA512 881cf37f59bfbc3d8a6a6d16226360b63cf3d5abc82bb25fa1d9f871aa3e620fa22a8ae6b0cec619633d08550b72ad289f16b75d5819e3e117de0607125b0140
    )
    z_vcpkg_acquire_msys_declare_package(
        # Matching mingw-w64-i686-gcc-fortran-15.2.0-9-any.pkg.tar.zst/.BUILDINFO
        URL "https://mirror.msys2.org/mingw/mingw32/mingw-w64-i686-zstd-1.5.7-1-any.pkg.tar.zst"
        SHA512 fa266dd3628322629412e64ff0f092f2a233ba05a65305cfffbdeeb82d954f681ed23e381cb3a5886034c9723bd40fd993303bdbe99f26fe179a69f3f7f8c4b5
        DEPS mingw-w64-i686-gcc-libs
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
