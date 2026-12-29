#include "genesis/device_buffer.hpp"
#include "genesis/cli.hpp"
#include "genesis/checkpoint.hpp"
#include "genesis/mass_diagnostics.cuh"
#include "genesis/device_config.hpp"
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

    return (W_NUM[q] * rho * (
        1.0f + 3.0f * cu
        + 4.5f * cu * cu
        - 1.5f * uu
    )) / W_DEN[q];
}


constexpr AirfoilGenome BASE_GENOME = {
    0.0f,
    0.4f,
    0.12f,
    0.0f
};

std::vector<unsigned char> build_geometry(
    const DeviceConfig& cfg,
    float angle_of_attack)
{
    AirfoilGenome GENOME = BASE_GENOME;
    GENOME.angle_of_attack = angle_of_attack;

    constexpr int SAMPLES = 512;
    constexpr float PI = 3.14159265358979323846f;

    std::vector<Point> polygon;
    polygon.reserve(2 * (SAMPLES + 1));

    const float angle =
        -GENOME.angle_of_attack * PI / 180.0f;

    const float c = std::cos(angle);
    const float s = std::sin(angle);

    auto transform = [&](Point p) -> Point {
        const float x = (p.x - 0.25f) * cfg.chord;
        const float y = p.y * cfg.chord;

        return {
            cfg.nx * 0.25f + x * c - y * s,
            cfg.ny * 0.5f + x * s + y * c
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

    std::vector<unsigned char> mask(cfg.cells, 0);

    for (int y = std::max(0, int(std::floor(min_y)));
         y <= std::min(cfg.ny - 1, int(std::ceil(max_y)));
         ++y) {

        for (int x = std::max(0, int(std::floor(min_x)));
             x <= std::min(cfg.nx - 1, int(std::ceil(max_x)));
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

            mask[y * cfg.nx + x] = inside ? 1 : 0;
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

__global__ void extract_macroscopic(
    const float* f,
    const unsigned char* solid,
    Macro* field,
    DeviceConfig cfg)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= cfg.cells) return;

    if (solid[id]) {
        field[id] = {1.0f, 0.0f, 0.0f};
        return;
    }

    float rho = 0.0f;
    float ux = 0.0f;
    float uy = 0.0f;

    for (int q = 0; q < Q; ++q) {
        const float value = f[q * cfg.cells + id];

        rho += value;
        ux += value * CX[q];
        uy += value * CY[q];
    }

    field[id] = {rho, ux / rho, uy / rho};
}

void save_field(
    const std::vector<Macro>& field,
    const std::vector<unsigned char>& solid,
    int step,
    const DeviceConfig& cfg,
    const std::string& output_directory)
{
    const std::string filename =
        output_directory + "/field_" +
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
    out << "DIMENSIONS " << cfg.nx << ' ' << cfg.ny << " 1\n";
    out << "ORIGIN 0 0 0\n";
    out << "SPACING 1 1 1\n";
    out << "POINT_DATA " << cfg.cells << '\n';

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



constexpr int FORCE_BLOCK = 256;

__global__ void calculate_force(
    const float* f,
    const unsigned char* solid,
    double* partial,
    DeviceConfig cfg)
{
    __shared__ double sx[FORCE_BLOCK];
    __shared__ double sy[FORCE_BLOCK];

    const int tid = threadIdx.x;
    const int id = blockIdx.x * blockDim.x + tid;

    double fx = 0.0;
    double fy = 0.0;

    if (id < cfg.cells && !solid[id]) {
        const int x = id % cfg.nx;
        const int y = id / cfg.nx;

        for (int q = 1; q < Q; ++q) {
            const int nx = x + CX[q];
            const int ny =
                (y + CY[q] + cfg.ny) % cfg.ny;

            if (nx < 0 || nx >= cfg.nx)
                continue;

            const int neighbor =
                ny * cfg.nx + nx;

            if (solid[neighbor]) {
                const double momentum =
                    2.0 * static_cast<double>(
                        f[q * cfg.cells + id]
                    );

                fx += momentum * CX[q];
                fy += momentum * CY[q];
            }
        }
    }

    sx[tid] = fx;
    sy[tid] = fy;

    __syncthreads();

    for (int stride = FORCE_BLOCK / 2;
         stride > 0;
         stride /= 2) {

        if (tid < stride) {
            sx[tid] += sx[tid + stride];
            sy[tid] += sy[tid + stride];
        }

        __syncthreads();
    }

    if (tid == 0) {
        partial[2 * blockIdx.x] = sx[0];
        partial[2 * blockIdx.x + 1] = sy[0];
    }
}

__global__ void reduce_force(
    const double* partial,
    double* force,
    int blocks)
{
    __shared__ double sx[FORCE_BLOCK];
    __shared__ double sy[FORCE_BLOCK];

    const int tid = threadIdx.x;

    double fx = 0.0;
    double fy = 0.0;

    for (int i = tid; i < blocks; i += FORCE_BLOCK) {
        fx += partial[2 * i];
        fy += partial[2 * i + 1];
    }

    sx[tid] = fx;
    sy[tid] = fy;

    __syncthreads();

    for (int stride = FORCE_BLOCK / 2;
         stride > 0;
         stride /= 2) {

        if (tid < stride) {
            sx[tid] += sx[tid + stride];
            sy[tid] += sy[tid + stride];
        }

        __syncthreads();
    }

    if (tid == 0) {
        force[0] = sx[0];
        force[1] = sy[0];
    }
}

int main(int argc, char** argv)
{
    try {
        for (int i = 1; i < argc; ++i) {
            if (std::string(argv[i]) == "--help") {
                print_help();
                return 0;
            }
        }

        const auto config = parse_cli(argc, argv);
        const auto cfg = make_device_config(config);
        const int STEPS = config.steps;
        constexpr int BLOCK = 256;
        const int GRID =
            (cfg.cells + BLOCK - 1) / BLOCK;

        std::filesystem::create_directories(
            config.output_directory
        );

        DeviceBuffer<float> a(cfg.cells * Q);
        DeviceBuffer<float> b(cfg.cells * Q);

        DeviceBuffer<unsigned char> solid(cfg.cells);
        DeviceBuffer<Macro> field(cfg.cells);

        std::vector<Macro> host_field(cfg.cells);
        std::vector<unsigned char> host_solid(cfg.cells);

        host_solid = build_geometry(
            cfg, config.angle_of_attack
        );

        GENESIS_CUDA_CHECK(cudaMemcpy(
            solid.data(),
            host_solid.data(),
            cfg.cells * sizeof(unsigned char),
            cudaMemcpyHostToDevice
        ));

        int completed_step = 0;

        if (!config.resume_file.empty()) {
            const auto restored =
                load_checkpoint(config.resume_file, config);

            a.upload(
                restored.populations.data(),
                restored.populations.size()
            );

            completed_step =
                static_cast<int>(restored.completed_step);

            std::cout << "[RESTART] Restored step: "
                      << completed_step << std::endl;
        } else {
            initialize<<<GRID, BLOCK>>>(
                a.data(), solid.data(), cfg
            );

            GENESIS_CUDA_CHECK(cudaGetLastError());
        }

        GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

        solid.download(host_solid.data(), cfg.cells);

        std::cout << "===== GENESIS CFD ENGINE =====\n";
        std::cout << "Airfoil: NACA 0012\n";
        std::cout << "AoA: "
                  << config.angle_of_attack << " deg\n";
        std::cout << "Chord: " << cfg.chord << '\n';
        std::cout << "Grid: " << cfg.nx << " x " << cfg.ny << '\n';
        std::cout << "Reynolds: " << cfg.reynolds << '\n';
        std::cout << "Tau: " << cfg.tau << '\n';
        std::cout << "Steps: " << STEPS << '\n';

        const auto start =
            std::chrono::steady_clock::now();

        float* current = a.data();
        float* next = b.data();

        if (!config.resume_file.empty() &&
            (std::filesystem::exists(
                config.output_directory + "/probe.csv") ||
             std::filesystem::exists(
                config.output_directory + "/forces.csv"))) {
            throw std::runtime_error(
                "Restart requires a fresh output directory"
            );
        }

        std::ofstream probe(config.output_directory + "/probe.csv");

        if (!probe) {
            throw std::runtime_error("Cannot open probe file");
        }

        probe << "step,ux,uy,rho\n";
        probe << std::setprecision(9);


        const int force_grid =
            (cfg.cells + FORCE_BLOCK - 1) / FORCE_BLOCK;

        DeviceBuffer<double> force_partial(
            static_cast<std::size_t>(force_grid) * 2
        );

        DeviceBuffer<double> force(2);

        constexpr int MASS_BLOCK =
            genesis::diagnostics::MASS_BLOCK;

        const int mass_grid =
            (cfg.cells + MASS_BLOCK - 1) / MASS_BLOCK;

        DeviceBuffer<double> mass_partial(mass_grid);
        DeviceBuffer<double> mass_result(1);
        DeviceBuffer<double> collision_residual(cfg.cells);

        auto measure_collision_residual = [&]() {
            genesis::diagnostics::calculate_residual
                <<<mass_grid, MASS_BLOCK>>>(
                    collision_residual.data(),
                    mass_partial.data(),
                    cfg.cells
                );

            GENESIS_CUDA_CHECK(cudaGetLastError());

            genesis::diagnostics::reduce_mass
                <<<1, MASS_BLOCK>>>(
                    mass_partial.data(),
                    mass_result.data(),
                    mass_grid
                );

            GENESIS_CUDA_CHECK(cudaGetLastError());

            double result = 0.0;
            mass_result.download(&result, 1);

            if (!std::isfinite(result))
                throw std::runtime_error(
                    "Invalid collision residual"
                );

            return result;
        };

        auto measure_mass = [&](const float* state) {
            genesis::diagnostics::calculate_mass
                <<<mass_grid, MASS_BLOCK>>>(
                    state,
                    solid.data(),
                    mass_partial.data(),
                    cfg
                );

            GENESIS_CUDA_CHECK(cudaGetLastError());

            genesis::diagnostics::reduce_mass
                <<<1, MASS_BLOCK>>>(
                    mass_partial.data(),
                    mass_result.data(),
                    mass_grid
                );

            GENESIS_CUDA_CHECK(cudaGetLastError());

            double result = 0.0;
            mass_result.download(&result, 1);

            if (!std::isfinite(result) || result <= 0.0) {
                throw std::runtime_error(
                    "Invalid total fluid mass"
                );
            }

            return result;
        };

        std::ofstream mass_file(
            config.output_directory + "/mass_budget.csv"
        );

        if (!mass_file) {
            throw std::runtime_error(
                "Cannot open mass diagnostics file"
            );
        }

        mass_file << std::setprecision(17);

        mass_file
            << "step,mass_before,mass_after_collision,"
            << "mass_after_boundary,stream_collision_delta,"
            << "boundary_delta,total_delta,"
            << "streaming_delta,collision_delta\n";


        std::ofstream force_file(
            config.output_directory + "/forces.csv"
        );

        if (!force_file) {
            throw std::runtime_error(
                "Cannot open force file"
            );
        }

        force_file << "step,fx,fy,cd,cl\n";
        force_file << std::setprecision(17);

        const double reference =
            0.5 * cfg.velocity * cfg.velocity * cfg.chord;

        thermal_guard();

        const int initial_step = completed_step;

        auto persist_checkpoint = [&](int step) {
            CheckpointState state;

            state.completed_step =
                static_cast<std::uint32_t>(step);

            state.populations.resize(
                static_cast<std::size_t>(cfg.cells) * Q
            );

            GENESIS_CUDA_CHECK(cudaMemcpy(
                state.populations.data(),
                current,
                state.populations.size() * sizeof(float),
                cudaMemcpyDeviceToHost
            ));

            probe.flush();
            force_file.flush();
            mass_file.flush();

            if (!probe || !force_file || !mass_file)
                throw std::runtime_error(
                    "Simulation output flush failed"
                );

            save_checkpoint(
                config.checkpoint_file,
                config,
                state
            );

            std::cout << "[CHECKPOINT] Saved step: "
                      << step << std::endl;
        };

        for (int step = completed_step;
             step < STEPS;) {
            ++step;


            if (step % config.sample_interval == 0) {
                calculate_force<<<force_grid, FORCE_BLOCK>>>(
                    current,
                    solid.data(),
                    force_partial.data(),
                    cfg
                );

                GENESIS_CUDA_CHECK(cudaGetLastError());

                reduce_force<<<1, FORCE_BLOCK>>>(
                    force_partial.data(),
                    force.data(),
                    force_grid
                );

                GENESIS_CUDA_CHECK(cudaGetLastError());

                double host_force[2];

                force.download(host_force, 2);

                const double fx = host_force[0];
                const double fy = host_force[1];

                if (!std::isfinite(fx) ||
                    !std::isfinite(fy)) {
                    throw std::runtime_error(
                        "Invalid force measurement"
                    );
                }

                const double cd = fx / reference;
                const double cl = fy / reference;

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

            const bool diagnose_mass =
                step % 1000 == 0;

            double mass_before = 0.0;
            double mass_after_collision = 0.0;

            if (diagnose_mass) {
                mass_before = measure_mass(current);
            }

            collide_stream<<<GRID, BLOCK>>>(
                current, next, solid.data(), cfg,
                diagnose_mass
                    ? collision_residual.data()
                    : nullptr
            );

            GENESIS_CUDA_CHECK(cudaGetLastError());

            if (diagnose_mass) {
                mass_after_collision = measure_mass(next);
            }

            apply_boundaries<<<
                (cfg.ny + BLOCK - 1) / BLOCK, BLOCK
            >>>(next, cfg);

            GENESIS_CUDA_CHECK(cudaGetLastError());

            if (diagnose_mass) {
                const double mass_after_boundary =
                    measure_mass(next);

                const double stream_collision_delta =
                    mass_after_collision - mass_before;

                const double boundary_delta =
                    mass_after_boundary - mass_after_collision;

                const double total_delta =
                    mass_after_boundary - mass_before;

                const double collision_delta =
                    measure_collision_residual();

                const double streaming_delta =
                    stream_collision_delta
                    - collision_delta;

                mass_file
                    << step << ','
                    << mass_before << ','
                    << mass_after_collision << ','
                    << mass_after_boundary << ','
                    << stream_collision_delta << ','
                    << boundary_delta << ','
                    << total_delta << ','
                    << streaming_delta << ','
                    << collision_delta << '\n';

                std::cout
                    << "[MASS] Step: " << step
                    << " | Streaming: "
                    << streaming_delta
                    << " | Collision: "
                    << collision_delta
                    << " | Boundary: "
                    << boundary_delta
                    << " | Total: "
                    << total_delta
                    << std::endl;
            }

            std::swap(current, next);
            completed_step = step;



            if (step % config.sample_interval == 0) {
                const int PROBE_X = cfg.nx / 4
                    + static_cast<int>(1.5f * cfg.chord);

                if (PROBE_X >= cfg.nx - 1) {
                    throw std::runtime_error(
                        "Probe outside simulation domain"
                    );
                }
                const int PROBE_Y = cfg.ny / 2;
                const int PROBE_ID =
                    PROBE_Y * cfg.nx + PROBE_X;

                float populations[Q];

                GENESIS_CUDA_CHECK(cudaMemcpy2D(
                    populations,
                    sizeof(float),
                    current + PROBE_ID,
                    cfg.cells * sizeof(float),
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

            if (step % 1000 == 0 ||
                step % config.field_interval == 0) {
                extract_macroscopic<<<GRID, BLOCK>>>(
                    current,
                    solid.data(),
                    field.data(), cfg
                );

                GENESIS_CUDA_CHECK(cudaGetLastError());

                field.download(
                    host_field.data(), cfg.cells
                );

                float max_speed = 0.0f;
                double mass = 0.0;

                for (int i = 0; i < cfg.cells; ++i) {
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

                if (step % config.field_interval == 0) {
                    save_field(
                        host_field, host_solid, step,
                        cfg, config.output_directory
                    );
                }
            }
            if (config.checkpoint_interval > 0 &&
                (step % config.checkpoint_interval == 0 ||
                 step == STEPS)) {
                persist_checkpoint(step);
            }

            if (step % config.thermal_interval == 0) {
                GENESIS_CUDA_CHECK(cudaDeviceSynchronize());
                thermal_guard();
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
                  << static_cast<double>(cfg.cells)
                     * (completed_step - initial_step) / seconds / 1e6
                  << '\n';

        std::cout << "Output: "
                  << config.output_directory << '\n';

        return 0;

    } catch (const std::exception& e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
