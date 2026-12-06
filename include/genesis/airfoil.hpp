#pragma once

#include <cmath>

namespace genesis {

struct AirfoilGenome {
    float camber;
    float camber_position;
    float thickness;
    float angle_of_attack;
};

struct Point {
    float x;
    float y;
};

struct AirfoilSection {
    Point upper;
    Point lower;
};

__host__ __device__
inline AirfoilSection evaluate_airfoil(
    const AirfoilGenome& g,
    float x)
{
    x = fminf(1.0f, fmaxf(0.0f, x));

    const float m = g.camber;
    const float p = g.camber_position;
    const float t = g.thickness;

    const float x2 = x * x;
    const float x3 = x2 * x;
    const float x4 = x3 * x;

    const float yt = 5.0f * t * (
        0.2969f * sqrtf(x)
        - 0.1260f * x
        - 0.3516f * x2
        + 0.2843f * x3
        - 0.1036f * x4
    );

    float yc;
    float dyc;

    if (x < p) {
        yc = m / (p * p)
             * (2.0f * p * x - x2);

        dyc = 2.0f * m / (p * p)
              * (p - x);
    } else {
        const float q = 1.0f - p;

        yc = m / (q * q)
             * (1.0f - 2.0f * p
                + 2.0f * p * x - x2);

        dyc = 2.0f * m / (q * q)
              * (p - x);
    }

    const float theta = atanf(dyc);

    return {
        {
            x - yt * sinf(theta),
            yc + yt * cosf(theta)
        },
        {
            x + yt * sinf(theta),
            yc - yt * cosf(theta)
        }
    };
}

__host__ __device__
inline bool valid_genome(const AirfoilGenome& g)
{
    return
        g.camber >= 0.0f &&
        g.camber <= 0.09f &&
        g.camber_position >= 0.1f &&
        g.camber_position <= 0.8f &&
        g.thickness >= 0.04f &&
        g.thickness <= 0.20f &&
        g.angle_of_attack >= -15.0f &&
        g.angle_of_attack <= 15.0f;
}

}
