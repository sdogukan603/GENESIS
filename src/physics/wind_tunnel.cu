#include "genesis/device_buffer.hpp"
#include "genesis/airfoil.hpp"
#include "genesis/thermal_guard.hpp"

#include <cuda_runtime.h>
#include <cmath>
#include <vector>
#include <fstream>
#include <iostream>
#include <iomanip>
#include <chrono>
#include <filesystem>
#include <algorithm>
#include <stdexcept>

using namespace genesis;

constexpr int NX = 2048;
constexpr int NY = 1024;
constexpr int CELLS = NX * NY;
constexpr int Q = 9;

constexpr float U = 0.06f;
constexpr float CHORD = 256.0f;
constexpr float RE = 1000.0f;

constexpr float NU = U * CHORD / RE;
constexpr float TAU = 0.5f + 3.0f * NU;
constexpr float OMEGA = 1.0f / TAU;

__device__ __constant__ int CX[Q] = {
    0, 1, 0, -1, 0, 1, -1, -1, 1
};

__device__ __constant__ int CY[Q] = {
    0, 0, 1, 0, -1, 1, 1, -1, -1
};

__device__ __constant__ int OPP[Q] = {
    0, 3, 4, 1, 2, 7, 8, 5, 6
};

__device__ __constant__ float W[Q] = {
    4.0f / 9.0f,
    1.0f / 9.0f,
    1.0f / 9.0f,
    1.0f / 9.0f,
    1.0f / 9.0f,
    1.0f / 36.0f,
    1.0f / 36.0f,
    1.0f / 36.0f,
    1.0f / 36.0f
};

struct Macro {
    float rho;
    float ux;
    float uy;
};

__device__ float equilibrium(
    int q, float rho, float ux, float uy)
{
    const float cu = CX[q] * ux + CY[q] * uy;
    const float uu = ux * ux + uy * uy;

    return W[q] * rho * (
        1.0f + 3.0f * cu
        + 4.5f * cu * cu
        - 1.5f * uu
    );
}


constexpr AirfoilGenome GENOME = {
    0.0f,
    0.4f,
    0.12f,
    0.0f
};

std::vector<unsigned char> build_geometry()
{
    constexpr int SAMPLES = 512;
    constexpr float PI = 3.14159265358979323846f;

    std::vector<Point> polygon;
    polygon.reserve(2 * (SAMPLES + 1));

    const float angle =
        -GENOME.angle_of_attack * PI / 180.0f;

    const float c = std::cos(angle);
    const float s = std::sin(angle);

    auto transform = [&](Point p) -> Point {
        const float x = (p.x - 0.25f) * CHORD;
        const float y = p.y * CHORD;

        return {
            NX * 0.25f + x * c - y * s,
            NY * 0.5f + x * s + y * c
        };
    };

    for (int i = 0; i <= SAMPLES; ++i) {
        const float theta =
            PI * static_cast<float>(i) / SAMPLES;

        const float x =
            0.5f * (1.0f - std::cos(theta));

        polygon.push_back(
            transform(evaluate_airfoil(GENOME, x).upper)
        );
    }

    for (int i = SAMPLES; i >= 0; --i) {
        const float theta =
            PI * static_cast<float>(i) / SAMPLES;

        const float x =
            0.5f * (1.0f - std::cos(theta));

        polygon.push_back(
            transform(evaluate_airfoil(GENOME, x).lower)
        );
    }

    float min_x = polygon[0].x;
    float max_x = polygon[0].x;
    float min_y = polygon[0].y;
    float max_y = polygon[0].y;

    for (const auto& p : polygon) {
        min_x = std::min(min_x, p.x);
        max_x = std::max(max_x, p.x);
        min_y = std::min(min_y, p.y);
        max_y = std::max(max_y, p.y);
    }

    std::vector<unsigned char> mask(CELLS, 0);

    for (int y = std::max(0, int(std::floor(min_y)));
         y <= std::min(NY - 1, int(std::ceil(max_y)));
         ++y) {

        for (int x = std::max(0, int(std::floor(min_x)));
             x <= std::min(NX - 1, int(std::ceil(max_x)));
             ++x) {

            bool inside = false;

            for (size_t i = 0, j = polygon.size() - 1;
                 i < polygon.size(); j = i++) {

                const auto& a = polygon[i];
                const auto& b = polygon[j];

                if ((a.y > y) != (b.y > y)) {
                    const float intersection =
                        (b.x - a.x) * (y - a.y)
                        / (b.y - a.y) + a.x;

                    if (x < intersection)
                        inside = !inside;
                }
            }

            mask[y * NX + x] = inside ? 1 : 0;
        }
    }

    const auto count = std::count(
        mask.begin(), mask.end(), 1
    );

    if (count == 0)
        throw std::runtime_error("Empty airfoil geometry");

    std::cout << "[GEOMETRY] Solid cells: "
              << count << '\n';

    return mask;
}


__global__ void initialize(
    float* f,
    unsigned char* solid)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= CELLS) return;



    const float ux = solid[id] ? 0.0f : U;
    const float uy = 0.0f;

    for (int q = 0; q < Q; ++q) {
        f[q * CELLS + id] =
            equilibrium(q, 1.0f, ux, uy);
    }
}

__global__ void collide_stream(
    const float* input,
    float* output,
    const unsigned char* solid)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= CELLS) return;

    const int x = id % NX;
    const int y = id / NX;

    if (solid[id]) {
        for (int q = 0; q < Q; ++q) {
            output[q * CELLS + id] =
                input[q * CELLS + id];
        }
        return;
    }

    float f[Q];

    for (int q = 0; q < Q; ++q) {
        const int sx = x - CX[q];
        const int sy = (y - CY[q] + NY) % NY;

        if (sx < 0 || sx >= NX) {
            f[q] = input[q * CELLS + id];
            continue;
        }

        const int source = sy * NX + sx;

        if (solid[source]) {
            f[q] = input[OPP[q] * CELLS + id];
        } else {
            f[q] = input[q * CELLS + source];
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

    for (int q = 0; q < Q; ++q) {
        const float feq =
            equilibrium(q, rho, ux, uy);

        output[q * CELLS + id] =
            f[q] - OMEGA * (f[q] - feq);
    }
}

__global__ void apply_boundaries(float* f)
{
    const int y =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (y >= NY) return;

    const int inlet = y * NX;
    const int outlet = y * NX + NX - 1;
    const int neighbor = outlet - 1;

    for (int q = 0; q < Q; ++q) {
        f[q * CELLS + inlet] =
            equilibrium(q, 1.0f, U, 0.0f);

        f[q * CELLS + outlet] =
            f[q * CELLS + neighbor];
    }
}

__global__ void extract_macroscopic(
    const float* f,
    const unsigned char* solid,
    Macro* field)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= CELLS) return;

    if (solid[id]) {
        field[id] = {1.0f, 0.0f, 0.0f};
        return;
    }

    float rho = 0.0f;
    float ux = 0.0f;
    float uy = 0.0f;

    for (int q = 0; q < Q; ++q) {
        const float value = f[q * CELLS + id];

        rho += value;
        ux += value * CX[q];
        uy += value * CY[q];
    }

    field[id] = {rho, ux / rho, uy / rho};
}

void save_field(
    const std::vector<Macro>& field,
    const std::vector<unsigned char>& solid,
    int step)
{
    const std::string filename =
        "output/wind_tunnel/field_" +
        std::to_string(step) + ".vtk";

    std::ofstream out(filename);

    if (!out) {
        throw std::runtime_error(
            "Cannot write VTK file"
        );
    }

    out << "# vtk DataFile Version 3.0\n";
    out << "GENESIS LBM step " << step << "\n";
    out << "ASCII\n";
    out << "DATASET STRUCTURED_POINTS\n";
    out << "DIMENSIONS " << NX << ' ' << NY << " 1\n";
    out << "ORIGIN 0 0 0\n";
    out << "SPACING 1 1 1\n";
    out << "POINT_DATA " << CELLS << '\n';

    out << "SCALARS velocity_magnitude float 1\n";
    out << "LOOKUP_TABLE default\n";

    for (const auto& m : field) {
        out << std::hypot(m.ux, m.uy) << '\n';
    }

    out << "SCALARS pressure float 1\n";
    out << "LOOKUP_TABLE default\n";

    for (const auto& m : field) {
        out << (m.rho - 1.0f) / 3.0f << '\n';
    }

    out << "SCALARS solid int 1\n";
    out << "LOOKUP_TABLE default\n";

    for (const auto value : solid) {
        out << static_cast<int>(value) << '\n';
    }

    out << "VECTORS velocity float\n";

    for (const auto& m : field) {
        out << m.ux << ' ' << m.uy << " 0\n";
    }

    if (!out) {
        throw std::runtime_error("VTK write failed");
    }
}


__global__ void calculate_force(
    const float* f,
    const unsigned char* solid,
    float* force)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= CELLS || solid[id]) return;

    const int x = id % NX;
    const int y = id / NX;

    float fx = 0.0f;
    float fy = 0.0f;

    for (int q = 1; q < Q; ++q) {
        const int sx = x + CX[q];
        const int sy = (y + CY[q] + NY) % NY;

        if (sx < 0 || sx >= NX) continue;

        const int neighbor = sy * NX + sx;

        if (solid[neighbor]) {
            const float momentum =
                2.0f * f[q * CELLS + id];

            fx += momentum * CX[q];
            fy += momentum * CY[q];
        }
    }

    if (fx != 0.0f) atomicAdd(&force[0], fx);
    if (fy != 0.0f) atomicAdd(&force[1], fy);
}

int main()
{
    try {
        constexpr int STEPS = 100000;
        constexpr int BLOCK = 256;
        constexpr int GRID =
            (CELLS + BLOCK - 1) / BLOCK;

        std::filesystem::create_directories(
            "output/wind_tunnel"
        );

        DeviceBuffer<float> a(CELLS * Q);
        DeviceBuffer<float> b(CELLS * Q);

        DeviceBuffer<unsigned char> solid(CELLS);
        DeviceBuffer<Macro> field(CELLS);

        std::vector<Macro> host_field(CELLS);
        std::vector<unsigned char> host_solid(CELLS);

        host_solid = build_geometry();

        GENESIS_CUDA_CHECK(cudaMemcpy(
            solid.data(),
            host_solid.data(),
            CELLS * sizeof(unsigned char),
            cudaMemcpyHostToDevice
        ));

        initialize<<<GRID, BLOCK>>>(
            a.data(), solid.data()
        );

        GENESIS_CUDA_CHECK(cudaGetLastError());
        GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

        solid.download(host_solid.data(), CELLS);

        std::cout << "===== GENESIS CFD ENGINE =====\n";
        std::cout << "Airfoil: NACA 0012\n";
        std::cout << "Chord: " << CHORD << '\n';
        std::cout << "Grid: " << NX << " x " << NY << '\n';
        std::cout << "Reynolds: " << RE << '\n';
        std::cout << "Tau: " << TAU << '\n';
        std::cout << "Steps: " << STEPS << '\n';

        const auto start =
            std::chrono::steady_clock::now();

        float* current = a.data();
        float* next = b.data();

        std::ofstream probe("output/wind_tunnel/probe.csv");

        if (!probe) {
            throw std::runtime_error("Cannot open probe file");
        }

        probe << "step,ux,uy,rho\n";
        probe << std::setprecision(9);


        DeviceBuffer<float> force(2);

        std::ofstream force_file(
            "output/wind_tunnel/forces.csv"
        );

        if (!force_file) {
            throw std::runtime_error(
                "Cannot open force file"
            );
        }

        force_file << "step,fx,fy,cd,cl\n";
        force_file << std::setprecision(9);

        constexpr float reference =
            0.5f * U * U * CHORD;

        thermal_guard();

        for (int step = 1; step <= STEPS; ++step) {


            if (step % 100 == 0) {
                GENESIS_CUDA_CHECK(cudaMemset(
                    force.data(), 0,
                    2 * sizeof(float)
                ));

                calculate_force<<<GRID, BLOCK>>>(
                    current,
                    solid.data(),
                    force.data()
                );

                GENESIS_CUDA_CHECK(
                    cudaGetLastError()
                );

                float host_force[2];

                force.download(host_force, 2);

                const float fx = host_force[0];
                const float fy = host_force[1];

                if (!std::isfinite(fx) ||
                    !std::isfinite(fy)) {
                    throw std::runtime_error(
                        "Invalid force measurement"
                    );
                }

                const float cd = fx / reference;
                const float cl = fy / reference;

                force_file << step << ','
                           << fx << ','
                           << fy << ','
                           << cd << ','
                           << cl << '\n';

                if (step % 1000 == 0) {
                    std::cout
                        << "[FORCE] Cd: " << cd
                        << " | Cl: " << cl
                        << '\n';
                }
            }

            collide_stream<<<GRID, BLOCK>>>(
                current, next, solid.data()
            );

            GENESIS_CUDA_CHECK(cudaGetLastError());

            apply_boundaries<<<
                (NY + BLOCK - 1) / BLOCK, BLOCK
            >>>(next);

            GENESIS_CUDA_CHECK(cudaGetLastError());

            std::swap(current, next);

            if (step % 100 == 0) {
                GENESIS_CUDA_CHECK(
                    cudaDeviceSynchronize()
                );

                thermal_guard();
            }

            if (step % 100 == 0) {
                constexpr int PROBE_X = NX / 4 + 384;
                constexpr int PROBE_Y = NY / 2;
                constexpr int PROBE_ID =
                    PROBE_Y * NX + PROBE_X;

                float populations[Q];

                GENESIS_CUDA_CHECK(cudaMemcpy2D(
                    populations,
                    sizeof(float),
                    current + PROBE_ID,
                    CELLS * sizeof(float),
                    sizeof(float),
                    Q,
                    cudaMemcpyDeviceToHost
                ));

                constexpr int cx[Q] =
                    {0,1,0,-1,0,1,-1,-1,1};

                constexpr int cy[Q] =
                    {0,0,1,0,-1,1,1,-1,-1};

                float rho = 0, ux = 0, uy = 0;

                for (int q = 0; q < Q; ++q) {
                    rho += populations[q];
                    ux += populations[q] * cx[q];
                    uy += populations[q] * cy[q];
                }

                if (!std::isfinite(rho) || rho <= 0) {
                    throw std::runtime_error(
                        "Invalid probe density"
                    );
                }

                probe << step << ','
                      << ux / rho << ','
                      << uy / rho << ','
                      << rho << '\n';
            }

            if (step % 1000 == 0) {
                extract_macroscopic<<<GRID, BLOCK>>>(
                    current,
                    solid.data(),
                    field.data()
                );

                GENESIS_CUDA_CHECK(cudaGetLastError());

                field.download(
                    host_field.data(), CELLS
                );

                float max_speed = 0.0f;
                double mass = 0.0;

                for (int i = 0; i < CELLS; ++i) {
                    if (host_solid[i]) continue;

                    const auto& m = host_field[i];

                    if (!std::isfinite(m.rho) ||
                        !std::isfinite(m.ux) ||
                        !std::isfinite(m.uy) ||
                        m.rho <= 0.0f) {
                        throw std::runtime_error(
                            "Numerical instability detected"
                        );
                    }

                    const float speed =
                        std::hypot(m.ux, m.uy);

                    max_speed =
                        std::max(max_speed, speed);

                    mass += m.rho;
                }

                std::cout
                    << "[STEP " << step << "] "
                    << "Max velocity: " << max_speed
                    << " | Mass: " << mass
                    << std::endl;

                if (step % 10000 == 0) {
                    save_field(
                        host_field, host_solid, step
                    );
                }
            }
        }

        GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

        const double seconds =
            std::chrono::duration<double>(
                std::chrono::steady_clock::now() - start
            ).count();

        std::cout << "\n===== SIMULATION COMPLETE =====\n";
        std::cout << "Elapsed: " << seconds << " s\n";

        std::cout << "End-to-end MLUPS: "
                  << static_cast<double>(CELLS)
                     * STEPS / seconds / 1e6
                  << '\n';

        std::cout << "Output: output/wind_tunnel/\n";

        return 0;

    } catch (const std::exception& e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
