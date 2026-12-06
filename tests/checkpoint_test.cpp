#include "genesis/checkpoint.hpp"

#include <filesystem>
#include <fstream>
#include <iostream>
#include <stdexcept>

using namespace genesis;

void require(bool condition, const char* message)
{
    if (!condition)
        throw std::runtime_error(message);
}

template<typename F>
void expect_failure(F operation)
{
    bool rejected = false;

    try {
        operation();
    } catch (const std::exception&) {
        rejected = true;
    }

    require(rejected, "Invalid checkpoint accepted");
}

int main()
{
    const std::filesystem::path path =
        "checkpoint_test.bin";

    try {
        SimulationConfig config;

        config.nx = 128;
        config.ny = 64;
        config.chord = 16;
        config.steps = 1000;

        CheckpointState original;

        original.completed_step = 500;

        original.populations.resize(
            config.cells() * 9
        );

        for (std::size_t i = 0;
             i < original.populations.size();
             ++i) {
            original.populations[i] =
                static_cast<float>(i % 97) / 97.0f;
        }

        save_checkpoint(path, config, original);

        const auto restored =
            load_checkpoint(path, config);

        require(
            restored.completed_step ==
            original.completed_step,
            "Iteration mismatch"
        );

        require(
            restored.populations ==
            original.populations,
            "Population mismatch"
        );

        std::cout << "[PASS] Binary round-trip\n";

        original.completed_step = 600;

        save_checkpoint(path, config, original);

        require(
            load_checkpoint(path, config)
                .completed_step == 600,
            "Replacement failed"
        );

        std::cout << "[PASS] Atomic replacement\n";

        auto incompatible = config;
        incompatible.reynolds = 2000;

        expect_failure([&] {
            load_checkpoint(path, incompatible);
        });

        std::cout << "[PASS] Configuration mismatch\n";

        auto shorter = config;
        shorter.steps = 400;

        expect_failure([&] {
            load_checkpoint(path, shorter);
        });

        std::cout << "[PASS] Invalid restart step\n";

        {
            std::fstream file(
                path,
                std::ios::binary |
                std::ios::in |
                std::ios::out
            );

            file.seekg(100);

            char byte = 0;
            file.read(&byte, 1);

            byte ^= 0x01;

            file.seekp(100);
            file.write(&byte, 1);
        }

        expect_failure([&] {
            load_checkpoint(path, config);
        });

        std::cout << "[PASS] Corruption detection\n";

        save_checkpoint(path, config, original);

        std::filesystem::resize_file(path, 100);

        expect_failure([&] {
            load_checkpoint(path, config);
        });

        std::cout << "[PASS] Truncation detection\n";

        save_checkpoint(path, config, original);

        {
            std::ofstream file(
                path,
                std::ios::binary | std::ios::app
            );

            file.put('X');
        }

        expect_failure([&] {
            load_checkpoint(path, config);
        });

        std::cout << "[PASS] Trailing data detection\n";

        std::filesystem::remove(path);

        std::cout << "All checkpoint tests passed\n";

        return 0;

    } catch (const std::exception& error) {
        std::filesystem::remove(path);

        std::cerr << error.what() << '\n';

        return 1;
    }
}
