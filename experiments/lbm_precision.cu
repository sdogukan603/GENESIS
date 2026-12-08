#include "genesis/device_buffer.hpp"
#include "genesis/thermal_guard.hpp"

#include <cuda_runtime.h>
#include <cmath>
#include <vector>
#include <iostream>
#include <iomanip>
#include <fstream>
#include <filesystem>
#include <chrono>
#include <stdexcept>
#include <algorithm>
#include <limits>
#include <string>

using namespace genesis;

constexpr int NX = 256;
constexpr int NY = 256;
constexpr int N = NX * NY;
constexpr int Q = 9;
constexpr int BLOCK = 256;
constexpr int GRID = (N + BLOCK - 1) / BLOCK;
constexpr int STEPS = 20000;

constexpr float OMEGA = 1.0f / 0.52304f;

__device__ __constant__ int CX[Q] = {
    0, 1, 0, -1, 0, 1, -1, -1, 1
};

__device__ __constant__ int CY[Q] = {
    0, 0, 1, 0, -1, 1, 1, -1, -1
};

__device__ __constant__ float W32[Q] = {
    4.0f/9.0f,
    1.0f/9.0f, 1.0f/9.0f,
    1.0f/9.0f, 1.0f/9.0f,
    1.0f/36.0f, 1.0f/36.0f,
    1.0f/36.0f, 1.0f/36.0f
};

__device__ __constant__ double W64[Q] = {
    4.0/9.0,
    1.0/9.0, 1.0/9.0,
    1.0/9.0, 1.0/9.0,
    1.0/36.0, 1.0/36.0,
    1.0/36.0, 1.0/36.0
};

template<int MODE>
__global__ void initialize(float* state)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= N) return;

    const int x = id % NX;
    const int y = id / NX;

    constexpr double PI = 3.14159265358979323846;

    const double ux =
        0.04 + 0.01 * sin(2.0 * PI * y / NY);

    const double uy =
        0.01 * sin(2.0 * PI * x / NX);

    const double drho =
        0.001 * cos(2.0 * PI * x / NX)
              * cos(2.0 * PI * y / NY);

    const double rho = 1.0 + drho;
    const double uu = ux * ux + uy * uy;

    for (int q = 0; q < Q; ++q) {
        const double cu =
            CX[q] * ux + CY[q] * uy;

        const double perturbation =
            3.0 * cu + 4.5 * cu * cu - 1.5 * uu;

        if constexpr (MODE >= 2) {
            state[q * N + id] =
                static_cast<float>(
                    W64[q] *
                    (drho + rho * perturbation)
                );
        } else {
            state[q * N + id] =
                static_cast<float>(
                    W64[q] * rho *
                    (1.0 + perturbation)
                );
        }
    }
}

template<int MODE>
__global__ void advance(
    const float* input,
    float* output)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= N) return;

    const int x = id % NX;
    const int y = id / NX;

    float f[Q];

    for (int q = 0; q < Q; ++q) {
        const int sx = (x - CX[q] + NX) % NX;
        const int sy = (y - CY[q] + NY) % NY;

        f[q] = input[q * N + sy * NX + sx];
    }

    if constexpr (MODE == 5) {
        float density = 0.0f;
        float mx = 0.0f;
        float my = 0.0f;

        for (int q = 0; q < Q; ++q) {
            density += f[q];
            mx += f[q] * CX[q];
            my += f[q] * CY[q];
        }

        const float rho = 1.0f + density;
        const float ux = mx / rho;
        const float uy = my / rho;
        const float uu = ux * ux + uy * uy;

        float post[Q];

        float rm = 0.0f;
        float rx = 0.0f;
        float ry = 0.0f;

        for (int q = 0; q < Q; ++q) {
            const float cu =
                CX[q] * ux + CY[q] * uy;

            const float geq =
                W32[q] * (
                    density + rho * (
                        3.0f * cu
                        + 4.5f * cu * cu
                        - 1.5f * uu
                    )
                );

            post[q] =
                f[q] - OMEGA * (f[q] - geq);

            const float residual =
                f[q] - post[q];

            rm += residual;
            rx += residual * CX[q];
            ry += residual * CY[q];
        }

        // Conservative moment correction.
        post[0] += rm;

        post[1] += 0.5f * rx;
        post[3] -= 0.5f * rx;

        post[2] += 0.5f * ry;
        post[4] -= 0.5f * ry;

        for (int q = 0; q < Q; ++q)
            output[q * N + id] = post[q];

        return;
    }

    if constexpr (MODE == 4) {
        double density = 0.0;
        double mx = 0.0;
        double my = 0.0;

        for (int q = 0; q < Q; ++q) {
            const double value =
                static_cast<double>(f[q]);

            density += value;
            mx += value * CX[q];
            my += value * CY[q];
        }

        const double rho = 1.0 + density;

        const double ux = mx / rho;
        const double uy = my / rho;
        const double uu = ux * ux + uy * uy;

        for (int q = 0; q < Q; ++q) {
            const double cu =
                CX[q] * ux + CY[q] * uy;

            const double geq =
                W64[q] * (
                    density + rho * (
                        3.0 * cu
                        + 4.5 * cu * cu
                        - 1.5 * uu
                    )
                );

            const double value =
                static_cast<double>(f[q]);

            const double post =
                value - static_cast<double>(OMEGA)
                      * (value - geq);

            output[q * N + id] =
                static_cast<float>(post);
        }

        return;
    }

    float density = 0.0f;
    float mx = 0.0f;
    float my = 0.0f;

    for (int q = 0; q < Q; ++q) {
        density += f[q];
        mx += f[q] * CX[q];
        my += f[q] * CY[q];
    }

    const float rho =
        MODE >= 2 ? 1.0f + density : density;

    const float ux = mx / rho;
    const float uy = my / rho;
    const float uu = ux * ux + uy * uy;

    for (int q = 0; q < Q; ++q) {
        const float cu =
            CX[q] * ux + CY[q] * uy;

        float feq;

        if constexpr (MODE == 0) {
            feq = W32[q] * rho * (
                1.0f + 3.0f * cu
                + 4.5f * cu * cu
                - 1.5f * uu
            );
        } else if constexpr (MODE == 1) {
            feq = static_cast<float>(
                W64[q] * rho * (
                    1.0f + 3.0f * cu
                    + 4.5f * cu * cu
                    - 1.5f * uu
                )
            );
        } else if constexpr (MODE == 2) {
            feq = W32[q] * (
                density + rho * (
                    3.0f * cu
                    + 4.5f * cu * cu
                    - 1.5f * uu
                )
            );
        } else {
            feq = static_cast<float>(
                W64[q] * (
                    density + rho * (
                        3.0f * cu
                        + 4.5f * cu * cu
                        - 1.5f * uu
                    )
                )
            );
        }

        output[q * N + id] =
            f[q] - OMEGA * (f[q] - feq);
    }
}

struct Totals {
    double mass = 0.0;
    double mx = 0.0;
    double my = 0.0;
};

template<int MODE>
Totals measure(
    const float* device,
    std::vector<float>& host)
{
    GENESIS_CUDA_CHECK(cudaMemcpy(
        host.data(),
        device,
        host.size() * sizeof(float),
        cudaMemcpyDeviceToHost
    ));

    constexpr int cx[Q] = {
        0, 1, 0, -1, 0, 1, -1, -1, 1
    };

    constexpr int cy[Q] = {
        0, 0, 1, 0, -1, 1, 1, -1, -1
    };

    Totals totals;

    if constexpr (MODE >= 2)
        totals.mass = static_cast<double>(N);

    for (int q = 0; q < Q; ++q) {
        for (int id = 0; id < N; ++id) {
            const double value = host[q * N + id];

            if (!std::isfinite(value))
                throw std::runtime_error(
                    "Non-finite population detected"
                );

            totals.mass += value;
            totals.mx += value * cx[q];
            totals.my += value * cy[q];
        }
    }

    return totals;
}

template<int MODE>
void run(const char* name, std::ofstream& csv)
{
    DeviceBuffer<float> a(N * Q);
    DeviceBuffer<float> b(N * Q);

    std::vector<float> host(N * Q);

    initialize<MODE><<<GRID, BLOCK>>>(a.data());

    GENESIS_CUDA_CHECK(cudaGetLastError());
    GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

    float* current = a.data();
    float* next = b.data();

    const Totals initial = measure<MODE>(
        current, host
    );

    std::cout << "\n===== " << name
              << " =====\n";

    const auto start =
        std::chrono::steady_clock::now();

    for (int step = 1; step <= STEPS; ++step) {
        advance<MODE><<<GRID, BLOCK>>>(
            current, next
        );

        GENESIS_CUDA_CHECK(cudaGetLastError());

        std::swap(current, next);

        if (step % 1000 == 0) {
            const Totals t =
                measure<MODE>(current, host);

            const double dm = t.mass - initial.mass;
            const double dx = t.mx - initial.mx;
            const double dy = t.my - initial.my;

            csv << name << ','
                << step << ','
                << t.mass << ','
                << dm << ','
                << dx << ','
                << dy << '\n';

            std::cout
                << "Step: " << step
                << " | dM: " << dm
                << " | dPx: " << dx
                << " | dPy: " << dy
                << '\n';

            thermal_guard();
        }
    }

    GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

    const double seconds =
        std::chrono::duration<double>(
            std::chrono::steady_clock::now()
            - start
        ).count();

    std::cout << "Elapsed: " << seconds << " s\n";

    std::cout << "End-to-end MLUPS: "
              << static_cast<double>(N) *
                 STEPS / seconds / 1e6
              << '\n';
}


constexpr double SHEAR_PI = 3.14159265358979323846;
constexpr double SHEAR_A = 0.02;
constexpr int SHEAR_MODE = 4;
constexpr int SHEAR_STEPS = 12000;
constexpr int SHEAR_SAMPLE = 500;

__global__ void initialize_shear(float* state)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= N) return;

    const int y = id / NX;

    const double ux = SHEAR_A * sin(
        2.0 * SHEAR_PI * SHEAR_MODE * y / NY
    );

    for (int q = 0; q < Q; ++q) {
        const double cu = CX[q] * ux;

        state[q * N + id] =
            static_cast<float>(
                W64[q] * (
                    3.0 * cu +
                    4.5 * cu * cu -
                    1.5 * ux * ux
                )
            );
    }
}

template<int MODE>
void run_shear(const char* name, std::ofstream& csv)
{
    DeviceBuffer<float> a(N * Q);
    DeviceBuffer<float> b(N * Q);

    std::vector<float> host(N * Q);

    initialize_shear<<<GRID, BLOCK>>>(a.data());

    GENESIS_CUDA_CHECK(cudaGetLastError());
    GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

    float* current = a.data();
    float* next = b.data();

    constexpr int cx[Q] = {
        0, 1, 0, -1, 0, 1, -1, -1, 1
    };

    constexpr int cy[Q] = {
        0, 0, 1, 0, -1, 1, 1, -1, -1
    };

    constexpr double w[Q] = {
        4.0/9.0,
        1.0/9.0, 1.0/9.0,
        1.0/9.0, 1.0/9.0,
        1.0/36.0, 1.0/36.0,
        1.0/36.0, 1.0/36.0
    };

    const double k =
        2.0 * SHEAR_PI * SHEAR_MODE / NY;

    const double nu =
        (1.0 / static_cast<double>(OMEGA)
         - 0.5) / 3.0;

    double initial_mass = 0.0;
    double initial_px = 0.0;
    double initial_py = 0.0;

    std::cout << "\n===== " << name
              << " =====\n";

    for (int step = 0; step <= SHEAR_STEPS; ++step) {
        if (step > 0) {
            advance<MODE><<<GRID, BLOCK>>>(
                current, next
            );

            GENESIS_CUDA_CHECK(cudaGetLastError());

            std::swap(current, next);
        }

        if (step % SHEAR_SAMPLE != 0)
            continue;

        GENESIS_CUDA_CHECK(cudaMemcpy(
            host.data(),
            current,
            host.size() * sizeof(float),
            cudaMemcpyDeviceToHost
        ));

        const double expected =
            SHEAR_A * std::exp(-nu * k * k * step);

        double projection = 0.0;
        double squared_error = 0.0;

        double mass = 0.0;
        double px = 0.0;
        double py = 0.0;

        double max_uy = 0.0;

        double min_population =
            std::numeric_limits<double>::infinity();

        for (int id = 0; id < N; ++id) {
            double rho = 1.0;
            double mx = 0.0;
            double my = 0.0;

            for (int q = 0; q < Q; ++q) {
                const double g = host[q * N + id];

                if (!std::isfinite(g))
                    throw std::runtime_error(
                        "Non-finite population"
                    );

                const double physical = g + w[q];

                min_population = std::min(
                    min_population, physical
                );

                rho += g;
                mx += g * cx[q];
                my += g * cy[q];
            }

            if (!std::isfinite(rho) || rho <= 0.0)
                throw std::runtime_error(
                    "Invalid density"
                );

            const double ux = mx / rho;
            const double uy = my / rho;

            const double wave =
                std::sin(k * (id / NX));

            const double error =
                ux - expected * wave;

            projection += ux * wave;
            squared_error += error * error + uy * uy;

            mass += rho;
            px += mx;
            py += my;

            max_uy = std::max(max_uy, std::abs(uy));
        }

        if (step == 0) {
            initial_mass = mass;
            initial_px = px;
            initial_py = py;
        }

        const double amplitude =
            2.0 * projection / N;

        const double normalized_l2 =
            std::sqrt(
                squared_error /
                (N * SHEAR_A * SHEAR_A / 2.0)
            );

        csv << name << ','
            << step << ','
            << amplitude << ','
            << expected << ','
            << normalized_l2 << ','
            << min_population << ','
            << mass - initial_mass << ','
            << px - initial_px << ','
            << py - initial_py << ','
            << max_uy << '\n';

        csv.flush();

        if (!csv)
            throw std::runtime_error(
                "Shear CSV write failed"
            );

        std::cout
            << "Step: " << step
            << " | A: " << amplitude
            << " | Exact: " << expected
            << " | L2: " << normalized_l2
            << " | Min f: " << min_population
            << '\n';

        if (min_population <= 0.0)
            throw std::runtime_error(
                "Non-positive physical population"
            );

        thermal_guard();
    }
}

void shear_wave_experiment()
{
    std::filesystem::create_directories(
        "output/shear_wave"
    );

    std::ofstream csv(
        "output/shear_wave/decay.csv"
    );

    if (!csv)
        throw std::runtime_error(
            "Cannot open shear-wave output"
        );

    csv << std::setprecision(17);

    csv << "model,step,amplitude,analytic,"
        << "normalized_l2,min_population,"
        << "mass_delta,momentum_x_delta,"
        << "momentum_y_delta,max_abs_uy\n";

    std::cout << std::setprecision(12);

    thermal_guard();

    run_shear<4>(
        "zero_centered_fp64_compute", csv
    );

    run_shear<5>(
        "zero_centered_conservative_fp32", csv
    );
}

int main(int argc, char** argv)
{
    try {
        if (argc == 2 &&
            std::string(argv[1]) == "--shear-wave") {
            shear_wave_experiment();
            return 0;
        }

        if (argc != 1)
            throw std::invalid_argument(
                "Unknown precision lab argument"
            );

        std::filesystem::create_directories(
            "output/precision_lab"
        );

        std::ofstream csv(
            "output/precision_lab/conservation.csv"
        );

        if (!csv)
            throw std::runtime_error(
                "Cannot open experiment output"
            );

        csv << std::setprecision(17);

        csv << "model,step,mass,mass_delta,"
            << "momentum_x_delta,"
            << "momentum_y_delta\n";

        std::cout << std::setprecision(12);

        thermal_guard();

        run<0>("conventional_fp32", csv);
        run<1>("mixed_weights_fp64", csv);
        run<2>("zero_centered_fp32", csv);
        run<3>("zero_centered_mixed", csv);
        run<4>("zero_centered_fp64_compute", csv);
        run<5>("zero_centered_conservative_fp32", csv);

        csv.flush();

        if (!csv)
            throw std::runtime_error(
                "Experiment output write failed"
            );

        return 0;
    } catch (const std::exception& e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
