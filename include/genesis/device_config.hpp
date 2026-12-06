#pragma once

#include "genesis/simulation_config.hpp"

#include <type_traits>
#include <limits>

namespace genesis {

struct DeviceConfig {
    int nx;
    int ny;
    int cells;

    float velocity;
    float chord;
    float reynolds;
    float tau;
    float omega;
};

static_assert(
    std::is_trivially_copyable_v<DeviceConfig>
);

static_assert(
    std::is_standard_layout_v<DeviceConfig>
);

inline DeviceConfig make_device_config(
    const SimulationConfig& config)
{
    config.validate();

    if (config.cells() >
        std::numeric_limits<int>::max() / 9) {
        throw std::overflow_error(
            "D2Q9 population index overflow"
        );
    }

    return {
        config.nx,
        config.ny,
        static_cast<int>(config.cells()),
        config.velocity,
        config.chord,
        config.reynolds,
        config.tau(),
        config.omega()
    };
}

}
