#pragma once

#include <cuda_runtime.h>
#include <stdexcept>
#include <string>

namespace genesis {

inline void cuda_check(
    cudaError_t result,
    const char* expression,
    const char* file,
    int line)
{
    if (result != cudaSuccess) {
        throw std::runtime_error(
            std::string("CUDA error: ") +
            cudaGetErrorString(result) +
            "\nExpression: " + expression +
            "\nLocation: " + file +
            ":" + std::to_string(line)
        );
    }
}

}

#define GENESIS_CUDA_CHECK(expr) \
    ::genesis::cuda_check(       \
        (expr), #expr, __FILE__, __LINE__)
