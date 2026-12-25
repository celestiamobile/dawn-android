#include <webgpu/webgpu.h>
#include <webgpu/webgpu_cpp.h>

int main() {
    auto instance = wgpu::CreateInstance();
    return instance ? 0 : 1;
}
