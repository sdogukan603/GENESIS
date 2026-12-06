#include "genesis/simulation_config.hpp"

#include <iostream>
#include <cmath>
#include <stdexcept>
#include <limits>

using namespace genesis;

void require(bool condition, const char* message)
{
    if (!condition)
        throw std::runtime_error(message);
}

template<typename F>
void expect_failure(F test)
{
    try {
        test();
    } catch (const std::exception&) {
        return;
    }

    throw std::runtime_error(
        "Expected validation failure"
    );
}

int main()
{
    try {
        SimulationConfig config;
        config.validate();

        require(
            config.cells() == 2097152,
            "Incorrect cell count"
        );

        require(
            std::abs(config.viscosity() - 0.01536f)
                < 1e-7f,
            "Incorrect viscosity"
        );

        require(
            std::abs(config.tau() - 0.54608f)
                < 1e-6f,
            "Incorrect tau"
        );

        require(
            std::abs(config.convective_time() - 23.4375)
                < 1e-5,
            "Incorrect convective time"
        );

        expect_failure([] {
            SimulationConfig c;
            c.reynolds = 0;
            c.validate();
        });

        expect_failure([] {
            SimulationConfig c;
            c.velocity = 0.5f;
            c.validate();
        });

        expect_failure([] {
            SimulationConfig c;
            c.nx = 0;
            c.validate();
        });

        expect_failure([] {
            SimulationConfig c;
            c.chord = 4096;
            c.validate();
        });

        expect_failure([] {
            SimulationConfig c;
            c.angle_of_attack = 90;
            c.validate();
        });

        expect_failure([] {
            SimulationConfig c;
            c.steps = -1;
            c.validate();
        });

        expect_failure([] {
            SimulationConfig c;
            c.nx = 100000;
            c.ny = 100000;
            c.validate();
        });

        expect_failure([] {
            SimulationConfig c;
            c.reynolds =
                std::numeric_limits<float>::quiet_NaN();
            c.validate();
        });

        std::cout
            << "[PASS] SimulationConfig tests\n";

        return 0;

    } catch (const std::exception& e) {
        std::cerr << "[FAIL] " << e.what() << '\n';
        return 1;
    }
}
