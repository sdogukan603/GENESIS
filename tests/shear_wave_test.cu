// Viscosity regression guard for the runtime solver's collide-stream kernel.
//
// A shear wave ux(y) = A sin(2 pi y / NY) does not vary in x. The kernel is
// periodic in y but not in x, so the grid has one measured column between two
// ghost columns that are refilled from it before every step. Its amplitude
// must decay as exp(-nu k^2 t), nu = (tau - 1/2) / 3.

#include "genesis/device_buffer.hpp"
#include "genesis/lbm_d2q9.cuh"

#include <cmath>
#include <iostream>
#include <utility>
#include <vector>

using namespace genesis;
using namespace genesis::lbm;

namespace {

constexpr int NX = 3;          // ghost, measured, ghost
constexpr int NY = 64;
constexpr float AMPLITUDE = 0.02f;
constexpr float TAU = 0.52304f;    // tau of the Re=1000, chord=128 case
constexpr int FIRST_STEP = 1000;   // skip the initial transient
constexpr int LAST_STEP = 10000;
constexpr double MAX_RELATIVE_ERROR = 0.01;
constexpr double TWO_PI = 6.28318530717958647692;

__global__ void initialize_shear_wave(float* f, DeviceConfig cfg)
{
    const int id = blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= cfg.cells) return;

    const int y = id / cfg.nx;
    const float ux = AMPLITUDE * sinf(
        static_cast<float>(TWO_PI) * y / cfg.ny);

    for (int q = 0; q < Q; ++q) {
        f[q * cfg.cells + id] = equilibrium(q, 1.0f, ux, 0.0f);
    }
}

__global__ void fill_ghost_columns(float* f, DeviceConfig cfg)
{
    const int y = blockIdx.x * blockDim.x + threadIdx.x;

    if (y >= cfg.ny) return;

    const int row = y * cfg.nx;

    for (int q = 0; q < Q; ++q) {
        const float value = f[q * cfg.cells + row + 1];
        f[q * cfg.cells + row] = value;
        f[q * cfg.cells + row + 2] = value;
    }
}

double amplitude(const std::vector<float>& f, const DeviceConfig& cfg)
{
    constexpr int ex[Q] = {0, 1, 0, -1, 0, 1, -1, -1, 1};
    double projection = 0.0;

    for (int y = 0; y < cfg.ny; ++y) {
        const int id = y * cfg.nx + 1;
        double rho = 0.0;
        double momentum = 0.0;

        for (int q = 0; q < Q; ++q) {
            const double value = f[q * cfg.cells + id];
            rho += value;
            momentum += value * ex[q];
        }

        projection += momentum / rho
            * std::sin(TWO_PI * y / cfg.ny);
    }

    return 2.0 * projection / cfg.ny;
}

}

int main()
{
    try {
        DeviceConfig cfg{};
        cfg.nx = NX;
        cfg.ny = NY;
        cfg.cells = NX * NY;
        cfg.tau = TAU;
        cfg.omega = 1.0f / TAU;

        DeviceBuffer<float> first(Q * cfg.cells);
        DeviceBuffer<float> second(Q * cfg.cells);
        DeviceBuffer<unsigned char> solid(cfg.cells);

        const std::vector<unsigned char> fluid(cfg.cells, 0);
        solid.upload(fluid.data(), fluid.size());

        constexpr int BLOCK = 256;
        const int blocks = (cfg.cells + BLOCK - 1) / BLOCK;

        initialize_shear_wave<<<blocks, BLOCK>>>(first.data(), cfg);
        GENESIS_CUDA_CHECK(cudaGetLastError());

        float* input = first.data();
        float* output = second.data();
        std::vector<float> host(Q * cfg.cells);
        double start = 0.0;

        for (int step = 1; step <= LAST_STEP; ++step) {
            fill_ghost_columns<<<1, BLOCK>>>(input, cfg);
            collide_stream<<<blocks, BLOCK>>>(
                input, output, solid.data(), cfg, nullptr);
            GENESIS_CUDA_CHECK(cudaGetLastError());
            std::swap(input, output);

            if (step == FIRST_STEP || step == LAST_STEP) {
                GENESIS_CUDA_CHECK(cudaMemcpy(
                    host.data(), input, host.size() * sizeof(float),
                    cudaMemcpyDeviceToHost));

                if (step == FIRST_STEP) start = amplitude(host, cfg);
            }
        }

        const double end = amplitude(host, cfg);
        const double k = TWO_PI / cfg.ny;
        const double measured =
            std::log(start / end) / (k * k * (LAST_STEP - FIRST_STEP));
        const double expected = (static_cast<double>(TAU) - 0.5) / 3.0;
        const double error = std::abs(measured / expected - 1.0);
        const bool passed =
            std::isfinite(error) && error < MAX_RELATIVE_ERROR;

        std::cout << (passed ? "[PASS]" : "[FAIL]")
                  << " viscosity measured=" << measured
                  << " expected=" << expected
                  << " relative_error=" << error << '\n';

        return passed ? 0 : 1;
    } catch (const std::exception& error) {
        std::cerr << "[FAIL] " << error.what() << '\n';
        return 1;
    }
}
