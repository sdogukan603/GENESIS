#include "genesis/airfoil.hpp"
#include "genesis/device_buffer.hpp"

#include <vector>
#include <fstream>
#include <iostream>
#include <iomanip>
#include <stdexcept>

using namespace genesis;

__global__ void generate_airfoil(
    AirfoilGenome genome,
    AirfoilSection* output,
    int count)
{
    const int i =
        blockIdx.x * blockDim.x + threadIdx.x;

    if (i >= count) return;

    constexpr float pi = 3.14159265358979323846f;

    const float x = 0.5f * (
        1.0f - cosf(pi * i / (count - 1))
    );

    output[i] = evaluate_airfoil(genome, x);
}

int main()
{
    try {
        constexpr int N = 512;

        const AirfoilGenome genome{
            0.04f,
            0.40f,
            0.12f,
            5.0f
        };

        if (!valid_genome(genome)) {
            throw std::runtime_error("Invalid genome");
        }

        DeviceBuffer<AirfoilSection> buffer(N);

        generate_airfoil<<<(N + 255) / 256, 256>>>(
            genome,
            buffer.data(),
            N
        );

        GENESIS_CUDA_CHECK(cudaGetLastError());
        GENESIS_CUDA_CHECK(cudaDeviceSynchronize());

        std::vector<AirfoilSection> sections(N);
        buffer.download(sections.data(), N);

        std::ofstream csv("output/airfoil.csv");

        if (!csv) {
            throw std::runtime_error(
                "Cannot open output/airfoil.csv"
            );
        }

        csv << "upper_x,upper_y,lower_x,lower_y\n";
        csv << std::setprecision(9);

        for (const auto& s : sections) {
            csv << s.upper.x << ','
                << s.upper.y << ','
                << s.lower.x << ','
                << s.lower.y << '\n';
        }

        csv.close();

        if (!csv) {
            throw std::runtime_error("CSV write failed");
        }

        std::cout << "[PASS] GPU geometry generation\n";
        std::cout << "Sections: " << N << '\n';
        std::cout << "Surface points: " << N * 2 << '\n';
        std::cout << "Output: output/airfoil.csv\n";

        return 0;

    } catch (const std::exception& e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
