#include <spirv_cross_c.h>

int main()
{
    unsigned major, minor, patch;
    spvc_get_version(&major, &minor, &patch);
    return static_cast<int>(major + minor + patch);
}
