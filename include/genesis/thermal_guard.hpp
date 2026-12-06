#pragma once

#include <cstdio>
#include <cmath>
#include <chrono>
#include <thread>
#include <iostream>
#include <stdexcept>

namespace genesis {

inline float gpu_temperature()
{
    FILE* pipe = popen(
        "nvidia-smi -i 0 "
        "--query-gpu=temperature.gpu "
        "--format=csv,noheader,nounits",
        "r"
    );

    if (!pipe) {
        throw std::runtime_error(
            "GPU telemetry unavailable"
        );
    }

    float temperature = 0.0f;

    const int result =
        fscanf(pipe, "%f", &temperature);

    const int status = pclose(pipe);

    if (result != 1 || status != 0 ||
        !std::isfinite(temperature) ||
        temperature < 0.0f ||
        temperature > 120.0f) {
        throw std::runtime_error(
            "Invalid GPU temperature reading"
        );
    }

    return temperature;
}

inline void thermal_guard()
{
    float temperature = gpu_temperature();

    if (temperature >= 80.0f) {
        std::cout << "[THERMAL] GPU: "
                  << temperature << " C\n";
    }

    if (temperature >= 85.0f) {
        throw std::runtime_error(
            "GPU thermal limit reached"
        );
    }

    if (temperature >= 83.0f) {
        std::cout << "[THERMAL] Cooling down...\n";

        do {
            std::this_thread::sleep_for(
                std::chrono::seconds(5)
            );

            temperature = gpu_temperature();

            if (temperature >= 85.0f) {
                throw std::runtime_error(
                    "GPU thermal limit reached"
                );
            }

        } while (temperature > 75.0f);
    }
}

}
