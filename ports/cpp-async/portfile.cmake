vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO microsoft/cpp-async
    REF "v${VERSION}"
    SHA512 ff7ec67af617985ac70a6d4555128261eadb2662b4ea4efeb0d0b9e63b3255c112cd2eaf0ff9e44a6980d116ca137351099091a0965d2ebacdf14384d00f2c53
    HEAD_REF main
)

file(COPY "${SOURCE_PATH}/include/async" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
