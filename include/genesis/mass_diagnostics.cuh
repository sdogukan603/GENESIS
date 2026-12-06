#pragma once

#include <cuda_runtime.h>
#include "genesis/device_config.hpp"

namespace genesis::diagnostics {

constexpr int MASS_BLOCK = 256;
constexpr int MASS_Q = 9;

__global__ void calculate_mass(
    const float* populations,
    const unsigned char* solid,
    double* partial,
    DeviceConfig cfg)
{
    __shared__ double shared[MASS_BLOCK];

    const int tid = threadIdx.x;
    const int id = blockIdx.x * blockDim.x + tid;

    double mass = 0.0;

    if (id < cfg.cells && !solid[id]) {
        for (int q = 0; q < MASS_Q; ++q) {
            mass += static_cast<double>(
                populations[q * cfg.cells + id]
            );
        }
    }

    shared[tid] = mass;

    __syncthreads();

    for (int stride = MASS_BLOCK / 2;
         stride > 0;
         stride /= 2) {

        if (tid < stride) {
            shared[tid] += shared[tid + stride];
        }

        __syncthreads();
    }

    if (tid == 0) {
        partial[blockIdx.x] = shared[0];
    }
}

__global__ void reduce_mass(
    const double* partial,
    double* result,
    int blocks)
{
    __shared__ double shared[MASS_BLOCK];

    const int tid = threadIdx.x;

    double mass = 0.0;

    for (int i = tid; i < blocks; i += MASS_BLOCK) {
        mass += partial[i];
    }

    shared[tid] = mass;

    __syncthreads();

    for (int stride = MASS_BLOCK / 2;
         stride > 0;
         stride /= 2) {

        if (tid < stride) {
            shared[tid] += shared[tid + stride];
        }

        __syncthreads();
    }

    if (tid == 0) {
        result[0] = shared[0];
    }
}


__global__ void calculate_residual(
    const double* residual,
    double* partial,
    int cells)
{
    __shared__ double shared[MASS_BLOCK];

    const int tid = threadIdx.x;
    const int id = blockIdx.x * blockDim.x + tid;

    shared[tid] =
        id < cells ? residual[id] : 0.0;

    __syncthreads();

    for (int stride = MASS_BLOCK / 2;
         stride > 0;
         stride /= 2) {

        if (tid < stride)
            shared[tid] += shared[tid + stride];

        __syncthreads();
    }

    if (tid == 0)
        partial[blockIdx.x] = shared[0];
}

}
