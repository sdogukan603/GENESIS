#include <cuda_runtime.h>
#include <iostream>
#include <cstdlib>
#include <cmath>

#define CUDA_CHECK(call)                                      \
    do {                                                      \
        cudaError_t error = (call);                           \
        if (error != cudaSuccess) {                           \
            std::cerr << "CUDA error: "                       \
                      << cudaGetErrorString(error)            \
                      << " at line " << __LINE__ << '\n';     \
            return EXIT_FAILURE;                              \
        }                                                     \
    } while (0)

__global__ void smoke_test(float* output)
{
    const int i = threadIdx.x;
    output[i] = static_cast<float>(i * i);
}

int main()
{
    int device_count = 0;
    CUDA_CHECK(cudaGetDeviceCount(&device_count));

    if (device_count == 0) {
        std::cerr << "No CUDA device found.\n";
        return EXIT_FAILURE;
    }

    cudaDeviceProp properties{};
    CUDA_CHECK(cudaGetDeviceProperties(&properties, 0));
    CUDA_CHECK(cudaSetDevice(0));

    std::cout << "====================================\n";
    std::cout << " GENESIS ENGINE v0.1.0\n";
    std::cout << "====================================\n";
    std::cout << "GPU: " << properties.name << '\n';
    std::cout << "Compute capability: "
              << properties.major << "."
              << properties.minor << '\n';
    std::cout << "VRAM: "
              << properties.totalGlobalMem / (1024 * 1024)
              << " MiB\n";
    std::cout << "SM count: "
              << properties.multiProcessorCount << '\n';

    constexpr int N = 256;

    float* device_output = nullptr;
    float host_output[N]{};

    CUDA_CHECK(cudaMalloc(
        &device_output, N * sizeof(float)
    ));

    smoke_test<<<1, N>>>(device_output);

    CUDA_CHECK(cudaGetLastError());
    CUDA_CHECK(cudaDeviceSynchronize());

    CUDA_CHECK(cudaMemcpy(
        host_output,
        device_output,
        N * sizeof(float),
        cudaMemcpyDeviceToHost
    ));

    CUDA_CHECK(cudaFree(device_output));

    for (int i = 0; i < N; ++i) {
        if (host_output[i] != static_cast<float>(i * i)) {
            std::cerr << "Verification failed at " << i << '\n';
            return EXIT_FAILURE;
        }
    }

    std::cout << "[PASS] CUDA kernel execution\n";
    std::cout << "[PASS] Device memory allocation\n";
    std::cout << "[PASS] GPU-to-CPU transfer\n";
    std::cout << "[PASS] Numerical verification\n";
    std::cout << "GENESIS engine is operational.\n";

    return EXIT_SUCCESS;
}
