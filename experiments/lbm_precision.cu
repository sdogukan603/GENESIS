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


struct AdaptiveResidual {
    double m;
    double x;
    double y;
};

__device__ inline AdaptiveResidual adaptive_residual(
    const float* before,
    const float* after)
{
    double d[Q];

    for (int q = 0; q < Q; ++q) {
        d[q] =
            static_cast<double>(before[q]) -
            static_cast<double>(after[q]);
    }

    return {
        (d[0] + (d[1] + d[3])) +
        ((d[2] + d[4]) +
         ((d[5] + d[6]) + (d[8] + d[7]))),

        (d[1] - d[3]) +
        ((d[5] - d[6]) + (d[8] - d[7])),

        (d[2] - d[4]) +
        ((d[5] - d[8]) + (d[6] - d[7]))
    };
}

__device__ inline void adaptive_copy(
    float* dst,
    const float* src)
{
    for (int q = 0; q < Q; ++q)
        dst[q] = src[q];
}

__device__ inline bool adaptive_better(
    AdaptiveResidual a,
    AdaptiveResidual b)
{
    const double ax = fabs(a.x);
    const double bx = fabs(b.x);

    if (ax != bx)
        return ax < bx;

    const double ay = fabs(a.y);
    const double by = fabs(b.y);

    if (ay != by)
        return ay < by;

    return fabs(a.m) < fabs(b.m);
}

__device__ inline void adaptive_consider(
    const float* before,
    float* candidate,
    AdaptiveResidual current,
    float* best,
    AdaptiveResidual& best_residual)
{
    const auto r0 =
        adaptive_residual(before, candidate);

    candidate[0] = __double2float_rn(
        static_cast<double>(candidate[0]) + r0.m
    );

    for (int q = 0; q < Q; ++q) {
        if (!isfinite(candidate[q]) ||
            !(static_cast<double>(candidate[q])
              + W64[q] > 0.0)) {
            return;
        }
    }

    const auto r =
        adaptive_residual(before, candidate);

    // Componentwise non-degradation.
    if (fabs(r.m) > fabs(current.m) ||
        fabs(r.x) > fabs(current.x) ||
        fabs(r.y) > fabs(current.y)) {
        return;
    }

    if (adaptive_better(r, best_residual)) {
        adaptive_copy(best, candidate);
        best_residual = r;
    }
}

__device__ inline void adaptive_moment_correct(
    const float* before,
    float* post)
{
    constexpr int pairs[2][3][2] = {
        {{1, 3}, {5, 6}, {8, 7}},
        {{2, 4}, {5, 8}, {6, 7}}
    };

    for (int pass = 0; pass < 2; ++pass) {
        const auto current =
            adaptive_residual(before, post);

        if (current.m == 0.0 &&
            current.x == 0.0 &&
            current.y == 0.0) {
            break;
        }

        float best[Q];
        float candidate[Q];

        adaptive_copy(best, post);

        auto best_residual = current;

        // Mass-only candidate.
        adaptive_copy(candidate, post);

        adaptive_consider(
            before, candidate, current,
            best, best_residual
        );

        for (int axis = 0; axis < 2; ++axis) {
            const double correction =
                0.5 * (
                    axis == 0
                    ? current.x
                    : current.y
                );

            if (correction == 0.0)
                continue;

            for (int pair = 0; pair < 3; ++pair) {
                const int a = pairs[axis][pair][0];
                const int b = pairs[axis][pair][1];

                for (int variant = 0;
                     variant < 3;
                     ++variant) {

                    adaptive_copy(candidate, post);

                    if (variant == 0) {
                        candidate[a] =
                            __double2float_rn(
                                static_cast<double>(
                                    post[a]
                                ) + correction
                            );

                        candidate[b] =
                            __double2float_rn(
                                static_cast<double>(
                                    post[b]
                                ) - correction
                            );

                    } else if (variant == 1) {
                        candidate[a] =
                            __double2float_rn(
                                static_cast<double>(
                                    post[a]
                                ) + correction
                            );

                        const double realized =
                            static_cast<double>(
                                candidate[a]
                            ) - post[a];

                        candidate[b] =
                            __double2float_rn(
                                static_cast<double>(
                                    post[b]
                                ) - realized
                            );

                    } else {
                        candidate[b] =
                            __double2float_rn(
                                static_cast<double>(
                                    post[b]
                                ) - correction
                            );

                        const double realized =
                            static_cast<double>(
                                post[b]
                            ) - candidate[b];

                        candidate[a] =
                            __double2float_rn(
                                static_cast<double>(
                                    post[a]
                                ) + realized
                            );
                    }

                    adaptive_consider(
                        before, candidate, current,
                        best, best_residual
                    );
                }
            }
        }

        // Balanced diagonal correction.
        adaptive_copy(candidate, post);

        for (int q = 5; q < Q; ++q) {
            const double correction =
                0.25 * (
                    CX[q] * current.x +
                    CY[q] * current.y
                );

            candidate[q] = __double2float_rn(
                static_cast<double>(post[q])
                + correction
            );
        }

        adaptive_consider(
            before, candidate, current,
            best, best_residual
        );

        if (!adaptive_better(
                best_residual, current)) {
            break;
        }

        adaptive_copy(post, best);
    }
}

template<int MODE>
__global__ void advance(
    const float* input,
    float* output,
    float omega)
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
                f[q] - omega * (f[q] - geq);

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

    if constexpr (MODE == 6 || MODE == 7) {
        float density = 0.0f;
        float mx = 0.0f;
        float my = 0.0f;

        for (int q = 0; q < Q; ++q) {
            density += f[q];
            mx += f[q] * CX[q];
            my += f[q] * CY[q];
        }

        if constexpr (MODE == 7) {
            density =
                (f[0] + (f[1] + f[3])) +
                ((f[2] + f[4]) +
                 ((f[5] + f[6]) + (f[8] + f[7])));

            mx = (f[1] - f[3]) +
                 ((f[5] - f[6]) + (f[8] - f[7]));

            my = (f[2] - f[4]) +
                 ((f[5] - f[8]) + (f[6] - f[7]));
        }

        const float rho = 1.0f + density;
        const float ux = mx / rho;
        const float uy = my / rho;
        const float uu = ux * ux + uy * uy;

        float post[Q];

        float residuals[Q];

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
                f[q] - omega * (f[q] - geq);

            const float residual =
                f[q] - post[q];

            residuals[q] = residual;
        }

        const float* r = residuals;

        const float rm =
            (r[0] + (r[1] + r[3])) +
            ((r[2] + r[4]) +
             ((r[5] + r[6]) + (r[8] + r[7])));

        const float rx =
            (r[1] - r[3]) +
            ((r[5] - r[6]) + (r[8] - r[7]));

        const float ry =
            (r[2] - r[4]) +
            ((r[5] - r[8]) + (r[6] - r[7]));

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

    if constexpr (MODE == 8 || MODE == 9 || MODE == 10) {
        float density = 0.0f;
        float mx = 0.0f;
        float my = 0.0f;

        for (int q = 0; q < Q; ++q) {
            density += f[q];
            mx += f[q] * CX[q];
            my += f[q] * CY[q];
        }

        if constexpr (MODE == 8 || MODE == 9 || MODE == 10) {
            density =
                (f[0] + (f[1] + f[3])) +
                ((f[2] + f[4]) +
                 ((f[5] + f[6]) + (f[8] + f[7])));

            mx = (f[1] - f[3]) +
                 ((f[5] - f[6]) + (f[8] - f[7]));

            my = (f[2] - f[4]) +
                 ((f[5] - f[8]) + (f[6] - f[7]));
        }

        const float rho = 1.0f + density;
        const float ux = mx / rho;
        const float uy = my / rho;
        const float uu = ux * ux + uy * uy;

        float post[Q];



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
                f[q] - omega * (f[q] - geq);


        }


        constexpr int PASSES = MODE == 8 ? 1 : 2;

        for (int pass = 0; pass < PASSES; ++pass) {
            double r[Q];

            for (int q = 0; q < Q; ++q) {
                r[q] =
                    static_cast<double>(f[q]) -
                    static_cast<double>(post[q]);
            }

            const double rm =
                (r[0] + (r[1] + r[3])) +
                ((r[2] + r[4]) +
                 ((r[5] + r[6]) + (r[8] + r[7])));

            const double rx =
                (r[1] - r[3]) +
                ((r[5] - r[6]) + (r[8] - r[7]));

            const double ry =
                (r[2] - r[4]) +
                ((r[5] - r[8]) + (r[6] - r[7]));

            post[0] = static_cast<float>(
                static_cast<double>(post[0]) + rm
            );

            post[1] = static_cast<float>(
                static_cast<double>(post[1]) + 0.5 * rx
            );

            post[3] = static_cast<float>(
                static_cast<double>(post[3]) - 0.5 * rx
            );

            post[2] = static_cast<float>(
                static_cast<double>(post[2]) + 0.5 * ry
            );

            post[4] = static_cast<float>(
                static_cast<double>(post[4]) - 0.5 * ry
            );
        }

        if constexpr (MODE == 10) {
            adaptive_moment_correct(f, post);
        }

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
                value - static_cast<double>(omega)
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
            f[q] - omega * (f[q] - feq);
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
            current, next, OMEGA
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

__global__ void initialize_shear(
    float* state,
    double initial_amplitude)
{
    const int id =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (id >= N) return;

    const int y = id / NX;

    const double ux = initial_amplitude * sin(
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
void run_shear(
    const char* name,
    std::ofstream& csv,
    float omega,
    double initial_amplitude,
    int steps = SHEAR_STEPS)
{
    DeviceBuffer<float> a(N * Q);
    DeviceBuffer<float> b(N * Q);

    std::vector<float> host(N * Q);

    initialize_shear<<<GRID, BLOCK>>>(
        a.data(), initial_amplitude
    );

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
        (1.0 / static_cast<double>(omega)
         - 0.5) / 3.0;

    double initial_mass = 0.0;
    double initial_px = 0.0;
    double initial_py = 0.0;

    std::cout << "\n===== " << name
              << " =====\n";

    for (int step = 0; step <= steps; ++step) {
        if (step > 0) {
            advance<MODE><<<GRID, BLOCK>>>(
                current, next, omega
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
            initial_amplitude * std::exp(-nu * k * k * step);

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
                (N * initial_amplitude * initial_amplitude / 2.0)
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

void shear_wave_experiment(
    const std::string& output_path,
    float omega,
    double initial_amplitude)
{
    std::filesystem::create_directories(
        std::filesystem::path(output_path).parent_path()
    );

    std::ofstream csv(
        output_path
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
        "zero_centered_fp64_compute", csv,
        omega, initial_amplitude
    );

    run_shear<5>(
        "zero_centered_conservative_fp32", csv,
        omega, initial_amplitude
    );
}


void shear_pairwise_experiment(
    const std::string& output_path,
    float omega,
    double initial_amplitude)
{
    std::filesystem::create_directories(
        std::filesystem::path(output_path).parent_path()
    );

    std::ofstream csv(
        output_path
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

    run_shear<6>(
        "pairwise_residual_fp32", csv,
        omega, initial_amplitude
    );

    run_shear<7>(
        "pairwise_full_fp32", csv,
        omega, initial_amplitude
    );
}


void shear_refinement_experiment(
    const std::string& output_path,
    float omega,
    double initial_amplitude)
{
    std::filesystem::create_directories(
        std::filesystem::path(output_path).parent_path()
    );

    std::ofstream csv(
        output_path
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

    run_shear<8>(
        "fp64_residual_single", csv,
        omega, initial_amplitude
    );

    run_shear<9>(
        "fp64_residual_double", csv,
        omega, initial_amplitude
    );
}


struct ShearCase {
    const char* name;
    float tau;
    double amplitude;
};

void shear_wave_sweep()
{
    constexpr ShearCase cases[] = {
        {"baseline",       0.52304f,  0.02},
        {"reversed",       0.52304f, -0.02},
        {"high_amplitude", 0.52304f,  0.05},
        {"medium_tau",     0.55f,     0.02},
        {"low_tau",        0.51f,     0.02},
        {"high_tau",       0.60f,     0.02}
    };

    for (const auto& c : cases) {
        const float omega = 1.0f / c.tau;

        std::cout
            << "\n===== SHEAR CASE: "
            << c.name << " =====\n"
            << "Tau: " << c.tau
            << " | Omega: " << omega
            << " | Initial amplitude: "
            << c.amplitude << '\n';

        const std::string path =
            std::string("output/shear_sweep/")
            + c.name + ".csv";

        shear_wave_experiment(
            path, omega, c.amplitude
        );

        GENESIS_CUDA_CHECK(
            cudaDeviceSynchronize()
        );

        thermal_guard();
    }
}

void shear_pairwise_sweep()
{
    constexpr ShearCase cases[] = {
        {"baseline",       0.52304f,  0.02},
        {"reversed",       0.52304f, -0.02},
        {"high_amplitude", 0.52304f,  0.05},
        {"medium_tau",     0.55f,     0.02},
        {"low_tau",        0.51f,     0.02},
        {"high_tau",       0.60f,     0.02}
    };

    for (const auto& c : cases) {
        const float omega = 1.0f / c.tau;

        std::cout
            << "\n===== SHEAR CASE: "
            << c.name << " =====\n"
            << "Tau: " << c.tau
            << " | Omega: " << omega
            << " | Initial amplitude: "
            << c.amplitude << '\n';

        const std::string path =
            std::string("output/shear_pairwise/")
            + c.name + ".csv";

        shear_pairwise_experiment(
            path, omega, c.amplitude
        );

        GENESIS_CUDA_CHECK(
            cudaDeviceSynchronize()
        );

        thermal_guard();
    }
}

void shear_refinement_sweep()
{
    constexpr ShearCase cases[] = {
        {"baseline",       0.52304f,  0.02},
        {"reversed",       0.52304f, -0.02},
        {"high_amplitude", 0.52304f,  0.05},
        {"medium_tau",     0.55f,     0.02},
        {"low_tau",        0.51f,     0.02},
        {"high_tau",       0.60f,     0.02}
    };

    for (const auto& c : cases) {
        const float omega = 1.0f / c.tau;

        std::cout
            << "\n===== SHEAR CASE: "
            << c.name << " =====\n"
            << "Tau: " << c.tau
            << " | Omega: " << omega
            << " | Initial amplitude: "
            << c.amplitude << '\n';

        const std::string path =
            std::string("output/shear_refinement/")
            + c.name + ".csv";

        shear_refinement_experiment(
            path, omega, c.amplitude
        );

        GENESIS_CUDA_CHECK(
            cudaDeviceSynchronize()
        );

        thermal_guard();
    }
}


struct CollisionAuditStats {
    long double signed_sum = 0.0L;
    long double absolute_sum = 0.0L;
    long double max_absolute = 0.0L;

    int nonzero_cells = 0;
    int worst_cell = -1;

    void add(long double value, int id)
    {
        const long double magnitude =
            std::abs(value);

        signed_sum += value;
        absolute_sum += magnitude;

        if (value != 0.0L)
            ++nonzero_cells;

        if (magnitude > max_absolute) {
            max_absolute = magnitude;
            worst_cell = id;
        }
    }
};

template<int MODE>
void audit_collision(
    const float* current,
    float* probe,
    float omega,
    int step,
    const std::vector<float>& before,
    std::vector<float>& after,
    std::ofstream& csv)
{
    advance<MODE><<<GRID, BLOCK>>>(
        current, probe, omega
    );

    GENESIS_CUDA_CHECK(cudaGetLastError());

    GENESIS_CUDA_CHECK(cudaMemcpy(
        after.data(),
        probe,
        after.size() * sizeof(float),
        cudaMemcpyDeviceToHost
    ));

    constexpr int cx[Q] = {
        0, 1, 0, -1, 0, 1, -1, -1, 1
    };

    constexpr int cy[Q] = {
        0, 0, 1, 0, -1, 1, 1, -1, -1
    };

    CollisionAuditStats stats[3];

    for (int id = 0; id < N; ++id) {
        const int x = id % NX;
        const int y = id / NX;

        long double dm = 0.0L;
        long double dx = 0.0L;
        long double dy = 0.0L;

        for (int q = 0; q < Q; ++q) {
            const int sx =
                (x - cx[q] + NX) % NX;

            const int sy =
                (y - cy[q] + NY) % NY;

            const float incoming =
                before[q * N + sy * NX + sx];

            const float outgoing =
                after[q * N + id];

            if (!std::isfinite(incoming) ||
                !std::isfinite(outgoing)) {
                throw std::runtime_error(
                    "Non-finite audit population"
                );
            }

            const long double delta =
                static_cast<long double>(outgoing)
                - static_cast<long double>(incoming);

            dm += delta;
            dx += delta * cx[q];
            dy += delta * cy[q];
        }

        stats[0].add(dm, id);
        stats[1].add(dx, id);
        stats[2].add(dy, id);
    }


    if constexpr (MODE == 9) {
        std::ofstream snapshot(
            "output/collision_audit/population_snapshots.csv",
            step == 0 ? std::ios::trunc : std::ios::app
        );

        if (!snapshot)
            throw std::runtime_error(
                "Cannot open population snapshots"
            );

        snapshot << std::setprecision(17);

        if (step == 0) {
            snapshot << "step,x,y";

            for (int q = 0; q < Q; ++q)
                snapshot << ",in" << q;

            for (int q = 0; q < Q; ++q)
                snapshot << ",out" << q;

            snapshot << '\n';
        }

        std::vector<int> selected;

        for (int y = 0; y < NY; ++y)
            selected.push_back(y * NX);

        for (const auto& a : stats) {
            if (a.worst_cell >= 0 &&
                std::find(
                    selected.begin(),
                    selected.end(),
                    a.worst_cell
                ) == selected.end()) {
                selected.push_back(a.worst_cell);
            }
        }

        for (int id : selected) {
            const int x = id % NX;
            const int y = id / NX;

            snapshot << step << ','
                     << x << ',' << y;

            for (int q = 0; q < Q; ++q) {
                const int sx =
                    (x - cx[q] + NX) % NX;

                const int sy =
                    (y - cy[q] + NY) % NY;

                snapshot << ','
                    << before[q * N + sy * NX + sx];
            }

            for (int q = 0; q < Q; ++q)
                snapshot << ','
                         << after[q * N + id];

            snapshot << '\n';
        }

        snapshot.flush();

        if (!snapshot)
            throw std::runtime_error(
                "Population snapshot write failed"
            );
    }

    constexpr const char* names[] = {
        "mass", "momentum_x", "momentum_y"
    };

    for (int i = 0; i < 3; ++i) {
        const auto& a = stats[i];

        const long double bias_ratio =
            a.absolute_sum > 0.0L
            ? std::abs(a.signed_sum) /
                a.absolute_sum
            : 0.0L;

        csv << MODE << ','
            << step << ','
            << names[i] << ','
            << a.signed_sum << ','
            << a.absolute_sum << ','
            << a.max_absolute << ','
            << a.nonzero_cells << ','
            << a.worst_cell << ','
            << bias_ratio << '\n';
    }

    csv.flush();

    if (!csv)
        throw std::runtime_error(
            "Collision audit write failed"
        );
}

void shear_collision_audit()
{
    constexpr float omega =
        1.0f / 0.52304f;

    constexpr double amplitude = 0.05;

    constexpr int samples[] = {
        0, 1, 2, 10, 100,
        500, 1000, 2000,
        4000, 8000, 11999
    };

    std::filesystem::create_directories(
        "output/collision_audit"
    );

    std::ofstream csv(
        "output/collision_audit/local_residual.csv"
    );

    if (!csv)
        throw std::runtime_error(
            "Cannot open collision audit output"
        );

    csv << std::scientific
        << std::setprecision(20);

    csv << "mode,step,quantity,signed_sum,"
        << "absolute_sum,max_absolute,"
        << "nonzero_cells,worst_cell,"
        << "bias_ratio\n";

    DeviceBuffer<float> a(N * Q);
    DeviceBuffer<float> b(N * Q);
    DeviceBuffer<float> probe(N * Q);

    std::vector<float> before(N * Q);
    std::vector<float> after(N * Q);

    thermal_guard();

    initialize_shear<<<GRID, BLOCK>>>(
        a.data(), amplitude
    );

    GENESIS_CUDA_CHECK(cudaGetLastError());
    GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

    float* current = a.data();
    float* next = b.data();

    for (int step = 0; step < 12000; ++step) {
        bool sample = false;

        for (int selected : samples) {
            if (step == selected) {
                sample = true;
                break;
            }
        }

        if (sample) {
            GENESIS_CUDA_CHECK(cudaMemcpy(
                before.data(),
                current,
                before.size() * sizeof(float),
                cudaMemcpyDeviceToHost
            ));

            audit_collision<7>(
                current, probe.data(),
                omega, step,
                before, after, csv
            );

            audit_collision<8>(
                current, probe.data(),
                omega, step,
                before, after, csv
            );

            audit_collision<9>(
                current, probe.data(),
                omega, step,
                before, after, csv
            );

            std::cout << "[AUDIT] Step "
                      << step << " completed\n";
        }

        // Only mode 9 advances the reference state.
        advance<9><<<GRID, BLOCK>>>(
            current, next, omega
        );

        GENESIS_CUDA_CHECK(cudaGetLastError());

        std::swap(current, next);

        if ((step + 1) % 500 == 0) {
            GENESIS_CUDA_CHECK(
                cudaDeviceSynchronize()
            );

            thermal_guard();
        }
    }

    GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

    std::cout
        << "[AUDIT] Collision investigation completed\n";
}


void shear_adaptive_experiment(bool pilot)
{
    std::filesystem::create_directories(
        "output/shear_adaptive"
    );

    const char* path = pilot
        ? "output/shear_adaptive/pilot.csv"
        : "output/shear_adaptive/high_amplitude.csv";

    std::ofstream csv(path);

    if (!csv)
        throw std::runtime_error(
            "Cannot open adaptive experiment output"
        );

    csv << std::setprecision(17);

    csv << "model,step,amplitude,analytic,"
        << "normalized_l2,min_population,"
        << "mass_delta,momentum_x_delta,"
        << "momentum_y_delta,max_abs_uy\n";

    const auto start =
        std::chrono::steady_clock::now();

    run_shear<10>(
        "adaptive_moment_fp32_storage",
        csv,
        1.0f / 0.52304f,
        0.05,
        pilot ? 2000 : 12000
    );

    const auto stop =
        std::chrono::steady_clock::now();

    const double elapsed =
        std::chrono::duration<double>(
            stop - start
        ).count();

    std::cout
        << "\n[ADAPTIVE] Elapsed: "
        << elapsed << " seconds\n";
}


void shear_adaptive_sweep()
{
    constexpr ShearCase cases[] = {
        {"baseline",   0.52304f,  0.02},
        {"reversed",   0.52304f, -0.02},
        {"medium_tau", 0.55f,     0.02},
        {"low_tau",    0.51f,     0.02},
        {"high_tau",   0.60f,     0.02}
    };

    std::filesystem::create_directories(
        "output/shear_adaptive"
    );

    for (const auto& c : cases) {
        thermal_guard();

        const std::string path =
            std::string("output/shear_adaptive/")
            + c.name + ".csv";

        std::ofstream csv(path);

        if (!csv)
            throw std::runtime_error(
                "Cannot open adaptive sweep output"
            );

        csv << std::setprecision(17);

        csv << "model,step,amplitude,analytic,"
            << "normalized_l2,min_population,"
            << "mass_delta,momentum_x_delta,"
            << "momentum_y_delta,max_abs_uy\n";

        std::cout << "\n===== ADAPTIVE CASE: "
                  << c.name << " =====\n";

        const auto start =
            std::chrono::steady_clock::now();

        run_shear<10>(
            "adaptive_moment_fp32_storage",
            csv,
            1.0f / c.tau,
            c.amplitude
        );

        const double elapsed =
            std::chrono::duration<double>(
                std::chrono::steady_clock::now()
                - start
            ).count();

        csv.flush();

        if (!csv)
            throw std::runtime_error(
                "Adaptive sweep write failed"
            );

        std::cout << "[ADAPTIVE] Elapsed: "
                  << elapsed << " seconds\n";

        thermal_guard();
    }
}

template<int MODE>
void benchmark_collision(
    int repetition,
    std::ofstream& csv)
{
    constexpr int WARMUP = 100;
    constexpr int ITERATIONS = 1000;

    constexpr float omega =
        1.0f / 0.52304f;

    DeviceBuffer<float> a(N * Q);
    DeviceBuffer<float> b(N * Q);

    thermal_guard();

    initialize_shear<<<GRID, BLOCK>>>(
        a.data(), 0.05
    );

    GENESIS_CUDA_CHECK(cudaGetLastError());

    float* current = a.data();
    float* next = b.data();

    for (int step = 0; step < WARMUP; ++step) {
        advance<MODE><<<GRID, BLOCK>>>(
            current, next, omega
        );

        GENESIS_CUDA_CHECK(cudaGetLastError());

        std::swap(current, next);
    }

    GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

    // Reset after warmup for identical initial states.
    initialize_shear<<<GRID, BLOCK>>>(
        a.data(), 0.05
    );

    GENESIS_CUDA_CHECK(cudaGetLastError());
    GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

    current = a.data();
    next = b.data();

    thermal_guard();

    cudaEvent_t start;
    cudaEvent_t stop;

    GENESIS_CUDA_CHECK(cudaEventCreate(&start));
    GENESIS_CUDA_CHECK(cudaEventCreate(&stop));

    GENESIS_CUDA_CHECK(cudaEventRecord(start));

    for (int step = 0; step < ITERATIONS; ++step) {
        advance<MODE><<<GRID, BLOCK>>>(
            current, next, omega
        );

        GENESIS_CUDA_CHECK(cudaGetLastError());

        std::swap(current, next);
    }

    GENESIS_CUDA_CHECK(cudaEventRecord(stop));
    GENESIS_CUDA_CHECK(cudaEventSynchronize(stop));

    float milliseconds = 0.0f;

    GENESIS_CUDA_CHECK(cudaEventElapsedTime(
        &milliseconds, start, stop
    ));

    GENESIS_CUDA_CHECK(cudaEventDestroy(start));
    GENESIS_CUDA_CHECK(cudaEventDestroy(stop));

    if (!std::isfinite(milliseconds) ||
        milliseconds <= 0.0f) {
        throw std::runtime_error(
            "Invalid benchmark duration"
        );
    }

    const double mlups =
        static_cast<double>(N) * ITERATIONS
        / (milliseconds * 1000.0);

    csv << MODE << ','
        << repetition << ','
        << ITERATIONS << ','
        << milliseconds << ','
        << mlups << '\n';

    csv.flush();

    if (!csv)
        throw std::runtime_error(
            "Benchmark write failed"
        );

    std::cout
        << "Mode " << MODE
        << " | Repetition " << repetition
        << " | " << milliseconds << " ms"
        << " | " << mlups << " MLUPS\n";

    thermal_guard();
}

void collision_benchmark()
{
    std::filesystem::create_directories(
        "output/collision_benchmark"
    );

    std::ofstream csv(
        "output/collision_benchmark/performance.csv"
    );

    if (!csv)
        throw std::runtime_error(
            "Cannot open benchmark output"
        );

    csv << std::setprecision(17);

    csv << "mode,repetition,iterations,"
        << "milliseconds,mlups\n";

    constexpr int modes[] = {
        4, 5, 6, 7, 8, 9, 10
    };

    for (int repetition = 0;
         repetition < 3;
         ++repetition) {

        for (int i = 0; i < 7; ++i) {
            const int mode =
                modes[(i + 2 * repetition) % 7];

            switch (mode) {
                case 4:
                    benchmark_collision<4>(
                        repetition, csv
                    );
                    break;
                case 5:
                    benchmark_collision<5>(
                        repetition, csv
                    );
                    break;
                case 6:
                    benchmark_collision<6>(
                        repetition, csv
                    );
                    break;
                case 7:
                    benchmark_collision<7>(
                        repetition, csv
                    );
                    break;
                case 8:
                    benchmark_collision<8>(
                        repetition, csv
                    );
                    break;
                case 9:
                    benchmark_collision<9>(
                        repetition, csv
                    );
                    break;
                case 10:
                    benchmark_collision<10>(
                        repetition, csv
                    );
                    break;
            }
        }
    }
}

int main(int argc, char** argv)
{
    try {
        if (argc == 2 &&
            std::string(argv[1]) == "--shear-wave") {
            shear_wave_experiment(
                "output/shear_wave/decay.csv",
                OMEGA, SHEAR_A
            );
            return 0;
        }

        if (argc == 2 &&
            std::string(argv[1]) == "--shear-sweep") {
            shear_wave_sweep();
            return 0;
        }

        if (argc == 2 &&
            std::string(argv[1]) == "--shear-pairwise") {
            shear_pairwise_sweep();
            return 0;
        }

        if (argc == 2 &&
            std::string(argv[1]) == "--shear-refinement") {
            shear_refinement_sweep();
            return 0;
        }

        if (argc == 2 &&
            std::string(argv[1]) == "--collision-audit") {
            shear_collision_audit();
            return 0;
        }

        if (argc == 2 &&
            std::string(argv[1]) == "--shear-adaptive-pilot") {
            shear_adaptive_experiment(true);
            return 0;
        }

        if (argc == 2 &&
            std::string(argv[1]) == "--shear-adaptive") {
            shear_adaptive_experiment(false);
            return 0;
        }

        if (argc == 2 &&
            std::string(argv[1]) == "--shear-adaptive-sweep") {
            shear_adaptive_sweep();
            return 0;
        }

        if (argc == 2 &&
            std::string(argv[1]) == "--collision-benchmark") {
            collision_benchmark();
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
