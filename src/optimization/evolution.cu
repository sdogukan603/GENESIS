#include "genesis/aerodynamics.hpp"
#include "genesis/device_buffer.hpp"
#include "genesis/thermal_guard.hpp"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <random>
#include <vector>

using namespace genesis;

__global__ void evaluate_population(
    const AirfoilGenome* population,
    AeroResult* results,
    FlowConditions flow,
    int count)
{
    const int i =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (i >= count) return;

    results[i] =
        evaluate_aerodynamics(population[i], flow);
}

int main()
{
    try {
        constexpr int N = 4096;
        constexpr int GENERATIONS = 200;
        constexpr int ELITE = 128;

        std::mt19937 rng(42);

        auto uniform = [&](float low, float high) {
            return std::uniform_real_distribution<float>(
                low, high
            )(rng);
        };

        std::normal_distribution<float> mutation(
            0.0f, 1.0f
        );

        std::vector<AirfoilGenome> population(N);
        std::vector<AirfoilGenome> next(N);
        std::vector<AeroResult> results(N);
        std::vector<int> ranking(N);

        for (auto& g : population) {
            g = {
                uniform(0.0f, 0.06f),
                uniform(0.2f, 0.7f),
                uniform(0.08f, 0.12f),
                uniform(0.0f, 8.0f)
            };
        }

        population[0] = {
            0.04f, 0.4f, 0.12f, 5.0f
        };

        DeviceBuffer<AirfoilGenome> gpu_population(N);
        DeviceBuffer<AeroResult> gpu_results(N);

        const FlowConditions flow{};

        std::ofstream history("output/evolution.csv");

        if (!history) {
            throw std::runtime_error(
                "Cannot create evolution.csv"
            );
        }

        history << std::setprecision(9);
        history <<
            "generation,camber,position,thickness,"
            "angle,cl,cd,efficiency,downforce,drag,"
            "fitness\n";

        AirfoilGenome best{};
        AeroResult best_result{};

        const auto start =
            std::chrono::steady_clock::now();

        for (int gen = 0; gen < GENERATIONS; ++gen) {
            if (gen % 10 == 0) {
                thermal_guard();
            }

            gpu_population.upload(
                population.data(), N
            );

            evaluate_population<<<(N + 255) / 256, 256>>>(
                gpu_population.data(),
                gpu_results.data(),
                flow,
                N
            );

            GENESIS_CUDA_CHECK(cudaGetLastError());
            GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

            gpu_results.download(results.data(), N);

            for (const auto& r : results) {
                if (!std::isfinite(r.fitness)) {
                    throw std::runtime_error(
                        "Non-finite fitness detected"
                    );
                }
            }

            std::iota(
                ranking.begin(), ranking.end(), 0
            );

            std::sort(
                ranking.begin(),
                ranking.end(),
                [&](int a, int b) {
                    return results[a].fitness >
                           results[b].fitness;
                }
            );

            best = population[ranking[0]];
            best_result = results[ranking[0]];

            history
                << gen << ','
                << best.camber << ','
                << best.camber_position << ','
                << best.thickness << ','
                << best.angle_of_attack << ','
                << best_result.cl << ','
                << best_result.cd << ','
                << best_result.efficiency << ','
                << best_result.downforce << ','
                << best_result.drag << ','
                << best_result.fitness << '\n';

            if (gen % 10 == 0 ||
                gen == GENERATIONS - 1) {
                std::cout
                    << "[GEN " << gen << "] "
                    << "Fitness: " << best_result.fitness
                    << " | Downforce: "
                    << best_result.downforce
                    << " N | Drag: "
                    << best_result.drag << " N\n";
            }

            if (gen == GENERATIONS - 1) break;

            for (int i = 0; i < ELITE; ++i) {
                next[i] = population[ranking[i]];
            }

            std::uniform_int_distribution<int>
                parent(0, ELITE - 1);

            for (int i = ELITE; i < N; ++i) {
                const auto& a =
                    population[ranking[parent(rng)]];

                const auto& b =
                    population[ranking[parent(rng)]];

                auto cross = [&](float x, float y) {
                    const float w = uniform(0.0f, 1.0f);
                    return w * x + (1.0f - w) * y;
                };

                const float scale =
                    1.0f - 0.9f * gen / GENERATIONS;

                next[i] = {
                    std::clamp(
                        cross(a.camber, b.camber) +
                        mutation(rng) * 0.005f * scale,
                        0.0f, 0.06f
                    ),
                    std::clamp(
                        cross(a.camber_position,
                              b.camber_position) +
                        mutation(rng) * 0.04f * scale,
                        0.2f, 0.7f
                    ),
                    std::clamp(
                        cross(a.thickness, b.thickness) +
                        mutation(rng) * 0.004f * scale,
                        0.08f, 0.12f
                    ),
                    std::clamp(
                        cross(a.angle_of_attack,
                              b.angle_of_attack) +
                        mutation(rng) * 0.8f * scale,
                        0.0f, 8.0f
                    )
                };
            }

            population.swap(next);
        }

        history.close();

        if (!history) {
            throw std::runtime_error(
                "Evolution CSV write failed"
            );
        }

        const auto end =
            std::chrono::steady_clock::now();

        const double seconds =
            std::chrono::duration<double>(
                end - start
            ).count();

        std::cout << "\n===== OPTIMIZATION COMPLETE =====\n";
        std::cout << "Evaluations: "
                  << N * GENERATIONS << '\n';
        std::cout << "Elapsed: "
                  << seconds << " seconds\n";
        std::cout << "Camber: "
                  << best.camber * 100 << "%\n";
        std::cout << "Camber position: "
                  << best.camber_position * 100 << "%\n";
        std::cout << "Thickness: "
                  << best.thickness * 100 << "%\n";
        std::cout << "Angle: "
                  << best.angle_of_attack << " deg\n";
        std::cout << "Downforce: "
                  << best_result.downforce << " N\n";
        std::cout << "Drag: "
                  << best_result.drag << " N\n";
        std::cout << "Fitness: "
                  << best_result.fitness << '\n';

        return 0;

    } catch (const std::exception& e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
