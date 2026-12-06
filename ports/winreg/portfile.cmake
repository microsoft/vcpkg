set(VCPKG_BUILD_TYPE release) # header-only port

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO GiovanniDicanio/WinReg
    REF "v${VERSION}"
    SHA512 7d921fbc973f245008175f925fa78b618480490c6c03de953a3c49461a24bcee9aa9b1a313be014bef865b1e5da936035ac6c8298d23b69c3ec354264ced6c0a
    HEAD_REF master
)

# Copy the library headers
file(COPY "${SOURCE_PATH}/Include/WinReg" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
