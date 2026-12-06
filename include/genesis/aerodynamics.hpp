#pragma once

#include "genesis/airfoil.hpp"

namespace genesis {

struct FlowConditions {
    float velocity = 80.0f;
    float density = 1.225f;
    float chord = 0.30f;
    float span = 1.0f;
};

struct AeroResult {
    float cl;
    float cd;
    float efficiency;
    float downforce;
    float drag;
    float fitness;
};

__host__ __device__
inline AeroResult evaluate_aerodynamics(
    const AirfoilGenome& g,
    const FlowConditions& flow)
{
    constexpr float pi = 3.14159265358979323846f;
    constexpr int samples = 128;

    const float alpha =
        g.angle_of_attack * pi / 180.0f;

    float integral = 0.0f;

    for (int i = 0; i < samples; ++i) {
        const float theta =
            pi * (i + 0.5f) / samples;

        const float x =
            0.5f * (1.0f - cosf(theta));

        const float m = g.camber;
        const float p = g.camber_position;

        float slope;

        if (x < p) {
            slope = 2.0f * m / (p * p) * (p - x);
        } else {
            const float q = 1.0f - p;
            slope = 2.0f * m / (q * q) * (p - x);
        }

        integral += slope * (1.0f - cosf(theta));
    }

    const float alpha_zero = integral / samples;

    const float cl_2d =
        2.0f * pi * (alpha - alpha_zero);

    const float aspect_ratio =
        flow.span / flow.chord;

    constexpr float oswald = 0.85f;

    const float cl = cl_2d /
        (1.0f + 2.0f / (oswald * aspect_ratio));

    const float profile_drag =
        0.008f +
        0.15f * g.thickness * g.thickness +
        0.04f * g.camber * g.camber;

    const float induced_drag =
        cl * cl / (pi * oswald * aspect_ratio);

    const float cd = profile_drag + induced_drag;

    const float area = flow.chord * flow.span;

    const float dynamic_pressure =
        0.5f * flow.density *
        flow.velocity * flow.velocity;

    const float downforce =
        dynamic_pressure * area * cl;

    const float drag =
        dynamic_pressure * area * cd;

    const float efficiency = cl / cd;

    const float fitness =
        downforce - 3.0f * drag;

    return {
        cl,
        cd,
        efficiency,
        downforce,
        drag,
        fitness
    };
}

}
