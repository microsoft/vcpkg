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
            message(FATAL_ERROR "MSYS2 no longer provides x86 Fortran. Set VCPKG_PROVIDED_FORTRAN=OFF and supply an external Fortran compiler in your triplet toolchain.")
        elseif("${VCPKG_TARGET_ARCHITECTURE}" STREQUAL "x64")
            set(mingw_path ucrt64)
            set(machine_flag -m64)
            vcpkg_acquire_msys(msys_root
                NO_DEFAULT_PACKAGES
                Z_DECLARE_EXTRA_PACKAGES_COMMAND "z_vcpkg_find_fortran_msys_declare_packages"
                PACKAGES mingw-w64-ucrt-x86_64-gcc-fortran mingw-w64-ucrt-x86_64-libgomp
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
    # primary package for x64
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-gcc-fortran-16.2.0-9-any.pkg.tar.zst"
        SHA512 c71479abef4906378f8503651af843a93200b76525a8d60f5b5aa7afce297e54b4e2b81aa48da8ff36d444b52b568a1d1a52b0f626496d5cba79ac8d79f0c4f4
        PROVIDES mingw-w64-ucrt-x86_64-fc
        DEPS mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-gmp mingw-w64-ucrt-x86_64-isl mingw-w64-ucrt-x86_64-libgfortran mingw-w64-ucrt-x86_64-libwinpthread mingw-w64-ucrt-x86_64-mpc mingw-w64-ucrt-x86_64-mpfr mingw-w64-ucrt-x86_64-zlib mingw-w64-ucrt-x86_64-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-binutils-2.47-6-any.pkg.tar.zst"
        SHA512 7192d8d4332f45ca05f6cf3e251ac0b79a27fdeb9d7739e56a81163fa139fd42f3779f9dc94dfd548d4693575b768cf899078d244e37a52cd074e4780d5dd9a6
        DEPS mingw-w64-ucrt-x86_64-gettext-runtime mingw-w64-ucrt-x86_64-zlib mingw-w64-ucrt-x86_64-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-crt-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 1104a3f86ca7ee315537eb7c64df6060717ecb7947c1f77b9c38051bcabf3066e1d5531206b9994cf30cc25a21fff426fd91bfbf4e729d38032c5ab24f03deca
        PROVIDES mingw-w64-ucrt-x86_64-crt-git
        DEPS mingw-w64-ucrt-x86_64-headers
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-gcc-16.2.0-9-any.pkg.tar.zst"
        SHA512 d26862b9952da4c276ebd91bd6cf6a94f663dd2828620de4a3663e7ad8b1cc89aa11e4402a78c304ea6803c3f892ea8c4f02963b9ce1e812610ade76b6aba032
        PROVIDES mingw-w64-ucrt-x86_64-cc
        DEPS mingw-w64-ucrt-x86_64-binutils mingw-w64-ucrt-x86_64-crt mingw-w64-ucrt-x86_64-gmp mingw-w64-ucrt-x86_64-headers mingw-w64-ucrt-x86_64-isl mingw-w64-ucrt-x86_64-libgcc mingw-w64-ucrt-x86_64-libstdc++ mingw-w64-ucrt-x86_64-mpc mingw-w64-ucrt-x86_64-mpfr mingw-w64-ucrt-x86_64-windows-default-manifest mingw-w64-ucrt-x86_64-winpthreads mingw-w64-ucrt-x86_64-zlib mingw-w64-ucrt-x86_64-zstd
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-headers-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 f2f707537cdb3aa125ff2ed74898ae9dd823118ebecefec2fa54dacb4c9157f62a0258436395bf77870de5161f56d684a24bf031c27b32b7bf5bbef99a02c6ce
        PROVIDES mingw-w64-ucrt-x86_64-headers-git
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-isl-0.28-2-any.pkg.tar.zst"
        SHA512 6ea442d27e40961209c5c0e6925b831664082705546faf5dade60865e85842916722cd4bfe6c0113f9acfa96e7edf6915abde9e55e23279f6515fd04c3b9ea9e
        DEPS mingw-w64-ucrt-x86_64-gmp
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-windows-default-manifest-20260815-2-any.pkg.tar.zst"
        SHA512 ffb8a33e65af36f1bd736026f5beb13a4cbc7d0141ab398cfc1e29a73db65293f90ff865ca5141bf304c35364c2c8b72bd64f4918440ac80bef9fcafbbfdbc1b
    )
    z_vcpkg_acquire_msys_declare_package(
        URL "https://mirror.msys2.org/mingw/ucrt64/mingw-w64-ucrt-x86_64-winpthreads-14.0.0.r861.g1ab7bf398-1-any.pkg.tar.zst"
        SHA512 e205b743ce7e62e8ea41e6c3b79a7a56e977964dfa7cc92bf1737de3441345d2e971709f2cf634d6f350162ef36a0824bccd2314d0729a70dee3aa89312f2ffa
        PROVIDES mingw-w64-ucrt-x86_64-winpthreads-git
        DEPS mingw-w64-ucrt-x86_64-crt mingw-w64-ucrt-x86_64-libwinpthread
    )
endmacro()
