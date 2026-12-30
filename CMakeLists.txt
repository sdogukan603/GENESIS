cmake_minimum_required(VERSION 3.28)

project(
    GENESIS
    VERSION 0.1.0
    DESCRIPTION "CUDA-Accelerated Autonomous Engineering Design Engine"
    LANGUAGES CXX CUDA
)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(CMAKE_CUDA_STANDARD 17)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)

set(CMAKE_CUDA_ARCHITECTURES 89)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

find_package(CUDAToolkit REQUIRED)

add_executable(genesis
    src/main.cu
)

target_include_directories(genesis PRIVATE include)

target_link_libraries(genesis PRIVATE CUDA::cudart)

enable_testing()

add_test(NAME cuda_smoke_test COMMAND genesis)

add_executable(device_buffer_test
    tests/device_buffer_test.cu
)

target_include_directories(
    device_buffer_test PRIVATE include
)

target_link_libraries(
    device_buffer_test PRIVATE CUDA::cudart
)

add_test(
    NAME device_buffer_test
    COMMAND device_buffer_test
)

add_executable(airfoil_demo
    src/geometry/airfoil.cu
)

target_include_directories(
    airfoil_demo PRIVATE include
)

target_link_libraries(
    airfoil_demo PRIVATE CUDA::cudart
)

add_executable(genesis_optimize
    src/optimization/evolution.cu
)

target_include_directories(
    genesis_optimize PRIVATE include
)

target_link_libraries(
    genesis_optimize PRIVATE CUDA::cudart
)

add_executable(genesis_lbm
    src/physics/lbm.cu
)

target_include_directories(
    genesis_lbm PRIVATE include
)

target_link_libraries(
    genesis_lbm PRIVATE CUDA::cudart
)

add_executable(genesis_lbm_validation
    src/physics/lbm_validation.cu
)

target_include_directories(
    genesis_lbm_validation PRIVATE include
)

target_link_libraries(
    genesis_lbm_validation PRIVATE CUDA::cudart
)

add_executable(genesis_lbm_forces
    src/physics/lbm_forces.cu
)

target_include_directories(
    genesis_lbm_forces PRIVATE include
)

target_link_libraries(
    genesis_lbm_forces PRIVATE CUDA::cudart
)

add_executable(genesis_wind_tunnel
    src/physics/wind_tunnel.cu
)

target_include_directories(
    genesis_wind_tunnel PRIVATE include
)

target_link_libraries(
    genesis_wind_tunnel PRIVATE CUDA::cudart
)

add_executable(simulation_config_test
    tests/simulation_config_test.cpp
)

target_include_directories(
    simulation_config_test PRIVATE include
)

add_test(
    NAME simulation_config_test
    COMMAND simulation_config_test
)

add_executable(cli_test
    tests/cli_test.cpp
)

target_include_directories(
    cli_test PRIVATE include
)

add_test(
    NAME cli_test
    COMMAND cli_test
)

add_executable(genesis_cfd
    src/physics/runtime_solver.cu
)

target_include_directories(
    genesis_cfd PRIVATE include
)

target_link_libraries(
    genesis_cfd PRIVATE CUDA::cudart
)

add_test(
    NAME cfd_cli_help
    COMMAND genesis_cfd --help
)

add_test(
    NAME cfd_invalid_configuration
    COMMAND genesis_cfd --re 0
)

set_tests_properties(
    cfd_invalid_configuration
    PROPERTIES WILL_FAIL TRUE
)

add_executable(checkpoint_test
    tests/checkpoint_test.cpp
)

target_include_directories(
    checkpoint_test PRIVATE include
)

add_test(
    NAME checkpoint_test
    COMMAND checkpoint_test
)

find_package(Python3 REQUIRED COMPONENTS Interpreter)

add_test(
    NAME cfd_restart_integration
    COMMAND
        ${Python3_EXECUTABLE}
        ${CMAKE_CURRENT_SOURCE_DIR}/tests/restart_integration_test.py
        $<TARGET_FILE:genesis_cfd>
)

set_tests_properties(
    cfd_restart_integration
    PROPERTIES
        TIMEOUT 120
        RUN_SERIAL TRUE
        LABELS "cuda;integration;regression"
)

add_test(
    NAME cfd_mass_conservation
    COMMAND
        ${Python3_EXECUTABLE}
        ${CMAKE_CURRENT_SOURCE_DIR}/tests/mass_conservation_test.py
        $<TARGET_FILE:genesis_cfd>
)

set_tests_properties(
    cfd_mass_conservation
    PROPERTIES
        TIMEOUT 120
        RUN_SERIAL TRUE
        LABELS "cuda;integration;regression"
)

add_executable(shear_wave_test
    tests/shear_wave_test.cu
)

target_include_directories(
    shear_wave_test PRIVATE include
)

target_link_libraries(
    shear_wave_test PRIVATE CUDA::cudart
)

add_test(
    NAME shear_wave_test
    COMMAND shear_wave_test
)

set_tests_properties(
    shear_wave_test
    PROPERTIES
        TIMEOUT 120
        LABELS "cuda;physics;regression"
)

add_executable(genesis_precision_lab
    experiments/lbm_precision.cu
)

target_include_directories(
    genesis_precision_lab PRIVATE include
)

target_link_libraries(
    genesis_precision_lab PRIVATE CUDA::cudart
)
