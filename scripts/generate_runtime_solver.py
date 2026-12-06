from pathlib import Path
import re

source = Path("src/physics/wind_tunnel.cu")
target = Path("src/physics/runtime_solver.cu")

s = source.read_text()


def replace(old, new):
    global s

    if old not in s:
        raise RuntimeError(f"Pattern not found: {old}")

    s = s.replace(old, new)


replace(
    '#include "genesis/device_buffer.hpp"',
    '''#include "genesis/device_buffer.hpp"
#include "genesis/cli.hpp"
#include "genesis/device_config.hpp"'''
)

start = s.index("constexpr int NX")
end = s.index("__device__ __constant__ int CX")

s = s[:start] + "constexpr int Q = 9;\n\n" + s[end:]

replace(
    "constexpr AirfoilGenome GENOME",
    "constexpr AirfoilGenome BASE_GENOME"
)

replace(
    "std::vector<unsigned char> build_geometry()",
    """std::vector<unsigned char> build_geometry(
    const DeviceConfig& cfg,
    float angle_of_attack)"""
)

replace(
    "    constexpr int SAMPLES = 512;",
    """    AirfoilGenome GENOME = BASE_GENOME;
    GENOME.angle_of_attack = angle_of_attack;

    constexpr int SAMPLES = 512;"""
)

replace(
    "    unsigned char* solid)\n{",
    "    unsigned char* solid,\n    DeviceConfig cfg)\n{"
)

replace(
    "    const unsigned char* solid)\n{",
    "    const unsigned char* solid,\n    DeviceConfig cfg)\n{"
)

replace(
    "__global__ void apply_boundaries(float* f)",
    """__global__ void apply_boundaries(
    float* f, DeviceConfig cfg)"""
)

replace(
    "    Macro* field)\n{",
    "    Macro* field,\n    DeviceConfig cfg)\n{"
)

replace(
    "    float* force)\n{",
    "    float* force,\n    DeviceConfig cfg)\n{"
)

replace(
    "    int step)\n{",
    """    int step,
    const DeviceConfig& cfg,
    const std::string& output_directory)
{"""
)

replace(
    '"output/wind_tunnel/field_"',
    'output_directory + "/field_"'
)

replace(
    "int main()",
    "int main(int argc, char** argv)"
)

replace(
    "        constexpr int STEPS = 100000;",
    """        for (int i = 1; i < argc; ++i) {
            if (std::string(argv[i]) == "--help") {
                print_help();
                return 0;
            }
        }

        const auto config = parse_cli(argc, argv);
        const auto cfg = make_device_config(config);
        const int STEPS = config.steps;"""
)

replace(
    "        constexpr int GRID =",
    "        const int GRID ="
)

replace(
    '"output/wind_tunnel"',
    "config.output_directory"
)

replace(
    '"output/wind_tunnel/probe.csv"',
    'config.output_directory + "/probe.csv"'
)

replace(
    '"output/wind_tunnel/forces.csv"',
    'config.output_directory + "/forces.csv"'
)

replace(
    "host_solid = build_geometry();",
    """host_solid = build_geometry(
            cfg, config.angle_of_attack
        );"""
)

replace(
    "a.data(), solid.data()",
    "a.data(), solid.data(), cfg"
)

replace(
    "current, next, solid.data()",
    "current, next, solid.data(), cfg"
)

replace(
    ">>>(next);",
    ">>>(next, cfg);"
)

replace(
    "force.data()\n                );",
    "force.data(), cfg\n                );"
)

replace(
    "field.data()\n                );",
    "field.data(), cfg\n                );"
)

replace(
    "host_field, host_solid, step",
    """host_field, host_solid, step,
                        cfg, config.output_directory"""
)

replace(
    "constexpr float reference",
    "const float reference"
)

replace(
    "constexpr int PROBE_X = NX / 4 + 384;",
    """const int PROBE_X = NX / 4
                    + static_cast<int>(1.5f * CHORD);

                if (PROBE_X >= NX - 1) {
                    throw std::runtime_error(
                        "Probe outside simulation domain"
                    );
                }"""
)

replace(
    "constexpr int PROBE_Y",
    "const int PROBE_Y"
)

replace(
    "constexpr int PROBE_ID",
    "const int PROBE_ID"
)

replace(
    "if (step % 100 == 0)",
    "if (step % config.sample_interval == 0)"
)

replace(
    """if (step % config.sample_interval == 0) {
                GENESIS_CUDA_CHECK(
                    cudaDeviceSynchronize()""",
    """if (step % config.thermal_interval == 0) {
                GENESIS_CUDA_CHECK(
                    cudaDeviceSynchronize()"""
)

replace(
    """if (step % 1000 == 0) {
                extract_macroscopic""",
    """if (step % 1000 == 0 ||
                step % config.field_interval == 0) {
                extract_macroscopic"""
)

replace(
    "if (step % 10000 == 0)",
    "if (step % config.field_interval == 0)"
)

replace(
    'std::cout << "Output: output/wind_tunnel/\\n";',
    '''std::cout << "Output: "
                  << config.output_directory << '\\n';'''
)

replace(
    'std::cout << "Airfoil: NACA 0012\\n";',
    '''std::cout << "Airfoil: NACA 0012\\n";
        std::cout << "AoA: "
                  << config.angle_of_attack << " deg\\n";'''
)

mapping = {
    "NX": "cfg.nx",
    "NY": "cfg.ny",
    "CELLS": "cfg.cells",
    "U": "cfg.velocity",
    "CHORD": "cfg.chord",
    "RE": "cfg.reynolds",
    "TAU": "cfg.tau",
    "OMEGA": "cfg.omega"
}

for old, new in mapping.items():
    s = re.sub(r"\b" + old + r"\b", new, s)

target.write_text(s)

print("[PASS] Runtime solver generated")
print(f"[PASS] Source: {target}")
