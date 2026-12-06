#include "genesis/device_buffer.hpp"

#include <iostream>
#include <vector>
#include <utility>

int main()
{
    try {
        constexpr std::size_t N = 1024;

        std::vector<float> input(N);
        std::vector<float> output(N);

        for (std::size_t i = 0; i < N; ++i) {
            input[i] = static_cast<float>(i);
        }

        genesis::DeviceBuffer<float> buffer(N);

        buffer.upload(input.data(), N);
        buffer.download(output.data(), N);

        if (input != output) {
            return 1;
        }

        std::cout << "[PASS] Memory round-trip\n";

        genesis::DeviceBuffer<float> moved(
            std::move(buffer)
        );

        if (buffer.data() != nullptr ||
            buffer.size() != 0 ||
            moved.size() != N) {
            return 1;
        }

        std::cout << "[PASS] Move semantics\n";

        try {
            moved.upload(input.data(), N + 1);
            return 1;
        } catch (const std::out_of_range&) {
            std::cout << "[PASS] Bounds checking\n";
        }

        try {
            moved.upload(nullptr, 1);
            return 1;
        } catch (const std::invalid_argument&) {
            std::cout << "[PASS] Null pointer checking\n";
        }

        genesis::DeviceBuffer<float> empty(0);
        empty.upload(nullptr, 0);

        std::cout << "[PASS] Empty buffer\n";

        return 0;

    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
