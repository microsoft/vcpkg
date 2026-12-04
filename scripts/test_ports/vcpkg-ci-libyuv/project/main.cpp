#include <cstdint>
#include <libyuv.h>

int main() {
    const uint8_t src_y[4] = {0x10, 0x20, 0x30, 0x40};
    const uint8_t src_uv[1] = {0x80};
    uint8_t dst_y[4] = {};
    uint8_t dst_uv[1] = {};
    return libyuv::I420Copy(src_y, 2, src_uv, 1, src_uv, 1, dst_y, 2, dst_uv, 1, dst_uv, 1, 2, 2) == 0 ? 0 : 1;
}
