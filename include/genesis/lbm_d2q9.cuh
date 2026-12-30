#pragma once

// D2Q9 BGK core shared by the runtime solver and its physics tests.

#include <cuda_runtime.h>
#include "genesis/device_config.hpp"

namespace genesis::lbm {

constexpr int Q = 9;

__device__ __constant__ int CX[Q] = {
    0, 1, 0, -1, 0, 1, -1, -1, 1
};

__device__ __constant__ int CY[Q] = {
    0, 0, 1, 0, -1, 1, 1, -1, -1
};

__device__ __constant__ int OPP[Q] = {
    0, 3, 4, 1, 2, 7, 8, 5, 6
};

// Lattice weights kept as integer numerator / denominator.
// FP32 4/9, 1/9 and 1/36 all round up by the same relative 2^-27,
// which scales every equilibrium and adds mass and momentum each step.
__device__ __constant__ float W_NUM[Q] = {
    4.0f, 1.0f, 1.0f, 1.0f, 1.0f, 1.0f, 1.0f, 1.0f, 1.0f
};

__device__ __constant__ float W_DEN[Q] = {
    9.0f, 9.0f, 9.0f, 9.0f, 9.0f, 36.0f, 36.0f, 36.0f, 36.0f
};

__device__ float equilibrium(
    int q, float rho, float ux, float uy)
{
    const float cu = CX[q] * ux + CY[q] * uy;
    const float uu = ux * ux + uy * uy;

    return (W_NUM[q] * rho * (
        1.0f + 3.0f * cu
        + 4.5f * cu * cu
        - 1.5f * uu
    )) / W_DEN[q];
}

__global__ void initialize(
    float* f,
    unsigned char* solid,
    DeviceConfig cfg)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= cfg.cells) return;



    const float ux = solid[id] ? 0.0f : cfg.velocity;
    const float uy = 0.0f;

    for (int q = 0; q < Q; ++q) {
        f[q * cfg.cells + id] =
            equilibrium(q, 1.0f, ux, uy);
    }
}

__global__ void collide_stream(
    const float* input,
    float* output,
    const unsigned char* solid,
    DeviceConfig cfg,
    double* collision_residual)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= cfg.cells) return;

    const int x = id % cfg.nx;
    const int y = id / cfg.nx;

    if (solid[id]) {
        if (collision_residual != nullptr)
            collision_residual[id] = 0.0;

        for (int q = 0; q < Q; ++q) {
            output[q * cfg.cells + id] =
                input[q * cfg.cells + id];
        }
        return;
    }

    float f[Q];

    for (int q = 0; q < Q; ++q) {
        const int sx = x - CX[q];
        const int sy = (y - CY[q] + cfg.ny) % cfg.ny;

        if (sx < 0 || sx >= cfg.nx) {
            f[q] = input[q * cfg.cells + id];
            continue;
        }

        const int source = sy * cfg.nx + sx;

        if (solid[source]) {
            f[q] = input[OPP[q] * cfg.cells + id];
        } else {
            f[q] = input[q * cfg.cells + source];
        }
    }

    float rho = 0.0f;
    float ux = 0.0f;
    float uy = 0.0f;

    for (int q = 0; q < Q; ++q) {
        rho += f[q];
        ux += f[q] * CX[q];
        uy += f[q] * CY[q];
    }

    ux /= rho;
    uy /= rho;

    double residual = 0.0;

    for (int q = 0; q < Q; ++q) {
        const float feq =
            equilibrium(q, rho, ux, uy);

        const float post_collision =
            f[q] - cfg.omega * (f[q] - feq);

        output[q * cfg.cells + id] = post_collision;

        if (collision_residual != nullptr) {
            residual +=
                static_cast<double>(post_collision)
                - static_cast<double>(f[q]);
        }
    }
    if (collision_residual != nullptr)
        collision_residual[id] = residual;
}

__global__ void apply_boundaries(
    float* f, DeviceConfig cfg)
{
    const int y =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (y >= cfg.ny) return;

    const int inlet = y * cfg.nx;
    const int outlet = y * cfg.nx + cfg.nx - 1;
    const int neighbor = outlet - 1;

    for (int q = 0; q < Q; ++q) {
        f[q * cfg.cells + inlet] =
            equilibrium(q, 1.0f, cfg.velocity, 0.0f);

        f[q * cfg.cells + outlet] =
            f[q * cfg.cells + neighbor];
    }
}

}
