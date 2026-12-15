vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO microsoft/krabsetw
    REF d626e49c41a2a324ad8b433b186703aa551373b3 # 4.5.0 as published on nuget.org; upstream has no release tags
    SHA512 ccac0cd18d26e05f2fdcb938d1c208eec096b80482850f6d6155a32c478dbff1c483189d2b26e06ec9ef658618f8a3ceb1933be42197820141eb5d5697b0cfb7
    HEAD_REF master
)

file(INSTALL "${SOURCE_PATH}/krabs/krabs/" DESTINATION "${CURRENT_PACKAGES_DIR}/include/krabs")
file(INSTALL "${SOURCE_PATH}/krabs/krabs.hpp" DESTINATION "${CURRENT_PACKAGES_DIR}/include")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
