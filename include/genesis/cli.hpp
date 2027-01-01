#pragma once

#include "genesis/simulation_config.hpp"

#include <string>
#include <stdexcept>
#include <iostream>

namespace genesis {

inline int parse_int(const std::string& value)
{
    std::size_t consumed = 0;
    const int result = std::stoi(value, &consumed);

    if (consumed != value.size())
        throw std::invalid_argument(
            "Invalid integer: " + value
        );

    return result;
}

inline float parse_float(const std::string& value)
{
    std::size_t consumed = 0;
    const float result = std::stof(value, &consumed);

    if (consumed != value.size() ||
        !std::isfinite(result))
        throw std::invalid_argument(
            "Invalid float: " + value
        );

    return result;
}

inline void print_help()
{
    std::cout <<
        "GENESIS CFD Engine\n\n"
        "Options:\n"
        "  --nx                Grid width\n"
        "  --ny                Grid height\n"
        "  --chord             Airfoil chord or cylinder diameter\n"
        "  --shape             Geometry (airfoil or cylinder)\n"
        "  --re                Reynolds number\n"
        "  --velocity          Lattice velocity\n"
        "  --aoa               Angle of attack (deg)\n"
        "  --steps             Simulation steps\n"
        "  --sample-interval   Force sampling interval\n"
        "  --field-interval    VTK output interval\n"
        "  --thermal-interval  Thermal check interval\n"
        "  --output            Output directory\n"
        "  --checkpoint-interval  Checkpoint frequency\n"
        "  --checkpoint-file      Checkpoint destination\n"
        "  --resume               Restore checkpoint\n"
        "  --help                 Show help\n";
}

inline SimulationConfig parse_cli(
    int argc,
    char** argv)
{
    SimulationConfig config;

    for (int i = 1; i < argc; ++i) {
        const std::string key = argv[i];

        if (i + 1 >= argc)
            throw std::invalid_argument(
                "Missing value for " + key
            );

        const std::string value = argv[++i];

        if (key == "--nx")
            config.nx = parse_int(value);
        else if (key == "--ny")
            config.ny = parse_int(value);
        else if (key == "--chord")
            config.chord = parse_float(value);
        else if (key == "--shape")
            config.shape = value;
        else if (key == "--re")
            config.reynolds = parse_float(value);
        else if (key == "--velocity")
            config.velocity = parse_float(value);
        else if (key == "--aoa")
            config.angle_of_attack = parse_float(value);
        else if (key == "--steps")
            config.steps = parse_int(value);
        else if (key == "--sample-interval")
            config.sample_interval = parse_int(value);
        else if (key == "--field-interval")
            config.field_interval = parse_int(value);
        else if (key == "--thermal-interval")
            config.thermal_interval = parse_int(value);
        else if (key == "--checkpoint-interval")
            config.checkpoint_interval = parse_int(value);
        else if (key == "--checkpoint-file")
            config.checkpoint_file = value;
        else if (key == "--resume")
            config.resume_file = value;
        else if (key == "--output")
            config.output_directory = value;
        else
            throw std::invalid_argument(
                "Unknown argument: " + key
            );
    }

    config.validate();

    return config;
}

}
