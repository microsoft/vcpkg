#include <co/str.h>

int main()
{
    const auto parts = str::split("coost:vcpkg", ':');
    return parts.size() == 2 && parts[0] == "coost" && parts[1] == "vcpkg" ? 0 : 1;
}
