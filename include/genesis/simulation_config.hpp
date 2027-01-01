#pragma once

#include <cmath>
#include <cstdint>
#include <limits>
#include <stdexcept>
#include <string>

namespace genesis {

struct SimulationConfig {
    int nx = 2048;
    int ny = 1024;

    float chord = 256.0f;
    float reynolds = 1000.0f;
    float velocity = 0.06f;
    float angle_of_attack = 0.0f;

    // Geometry type used to construct the solid obstacle.
    std::string shape = "airfoil";

    int steps = 100000;
    int sample_interval = 100;
    int field_interval = 10000;
    int thermal_interval = 100;

    int checkpoint_interval = 0;

    std::string checkpoint_file;
    std::string resume_file;

    std::string output_directory =
        "output/wind_tunnel";

    [[nodiscard]] std::int64_t cells() const
    {
        return static_cast<std::int64_t>(nx) * ny;
    }

    [[nodiscard]] float viscosity() const
    {
        return velocity * chord / reynolds;
    }

    [[nodiscard]] float tau() const
    {
        return 0.5f + 3.0f * viscosity();
    }

    [[nodiscard]] float omega() const
    {
        return 1.0f / tau();
    }

    [[nodiscard]] float mach() const
    {
        return velocity * std::sqrt(3.0f);
    }

    [[nodiscard]] float force_reference() const
    {
        return 0.5f * velocity * velocity * chord;
    }

    [[nodiscard]] double convective_time() const
    {
        return static_cast<double>(steps)
             * velocity / chord;
    }

    void validate() const
    {
        // Reject unsupported obstacle geometries.
        if (shape != "airfoil" && shape != "cylinder")
            throw std::invalid_argument(
                "Invalid shape: " + shape
            );

        if (shape == "cylinder" && angle_of_attack != 0.0f)
            throw std::invalid_argument(
                "Cylinder does not support angle of attack"
            );

        if (nx < 64 || ny < 64)
            throw std::invalid_argument(
                "Grid dimensions must be >= 64"
            );

        if (cells() >
            std::numeric_limits<int>::max() / 9)
            throw std::overflow_error(
                "D2Q9 indexing capacity exceeded"
            );

        if (!std::isfinite(chord) ||
            chord < 16.0f ||
            chord > nx / 4.0f ||
            chord > ny / 2.0f)
            throw std::invalid_argument(
                "Invalid chord length"
            );

        if (!std::isfinite(reynolds) ||
            reynolds <= 0.0f)
            throw std::invalid_argument(
                "Invalid Reynolds number"
            );

        if (!std::isfinite(velocity) ||
            velocity <= 0.0f ||
            mach() > 0.2f)
            throw std::invalid_argument(
                "Invalid lattice velocity or Mach number"
            );

        if (!std::isfinite(angle_of_attack) ||
            std::abs(angle_of_attack) > 15.0f)
            throw std::invalid_argument(
                "Invalid angle of attack"
            );

        if (!std::isfinite(tau()) ||
            tau() <= 0.5f)
            throw std::invalid_argument(
                "Invalid relaxation time"
            );

        if (steps <= 0 ||
            sample_interval <= 0 ||
            field_interval <= 0 ||
            thermal_interval <= 0)
            throw std::invalid_argument(
                "Invalid simulation intervals"
            );

        if (checkpoint_interval < 0)
            throw std::invalid_argument(
                "Invalid checkpoint interval"
            );

        if (checkpoint_interval > 0 &&
            checkpoint_file.empty())
            throw std::invalid_argument(
                "Checkpoint file required"
            );

        if (output_directory.empty())
            throw std::invalid_argument(
                "Empty output directory"
            );
    }
};

}
