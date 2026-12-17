vcpkg_download_distfile(single_header
    URLS "https://github.com/approvals/ApprovalTests.cpp/releases/download/v.${VERSION}/ApprovalTests.v.${VERSION}.hpp"
    FILENAME "ApprovalTests.v.${VERSION}.hpp"
    SHA512 93c2cc7aea3cede45fca45d15d7f59e2a69c81b5b2b6557ea59324b4993103a5766b9832733894e01a417f1f8a1065186d9a2ae22e24ecf5109f8d30a45fd19d
)

vcpkg_download_distfile(license_file
    URLS "https://raw.githubusercontent.com/approvals/ApprovalTests.cpp/v.${VERSION}/LICENSE"
    FILENAME "ApprovalTestsLicense.v.${VERSION}"
    SHA512 dc6b68d13b8cf959644b935f1192b02c71aa7a5cf653bd43b4480fa89eec8d4d3f16a2278ec8c3b40ab1fdb233b3173a78fd83590d6f739e0c9e8ff56c282557
)

file(INSTALL "${single_header}" DESTINATION "${CURRENT_PACKAGES_DIR}/include" RENAME ApprovalTests.hpp)
vcpkg_install_copyright(FILE_LIST "${license_file}")
