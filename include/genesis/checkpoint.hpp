#pragma once

#include "genesis/simulation_config.hpp"

#include <array>
#include <cstdint>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <limits>
#include <stdexcept>
#include <type_traits>
#include <vector>

namespace genesis {

namespace checkpoint_detail {

constexpr std::array<char, 8> MAGIC = {
    'G', 'E', 'N', 'C', 'H', 'K', 'P', 'T'
};

constexpr std::uint32_t VERSION = 1;

constexpr std::uint64_t FNV_OFFSET =
    14695981039346656037ULL;

constexpr std::uint64_t FNV_PRIME =
    1099511628211ULL;

inline void hash_bytes(
    std::uint64_t& hash,
    const void* data,
    std::size_t size)
{
    const auto* bytes =
        static_cast<const unsigned char*>(data);

    for (std::size_t i = 0; i < size; ++i) {
        hash ^= bytes[i];
        hash *= FNV_PRIME;
    }
}

inline void write_bytes(
    std::ostream& out,
    const void* data,
    std::size_t size,
    std::uint64_t& hash)
{
    out.write(
        static_cast<const char*>(data),
        static_cast<std::streamsize>(size)
    );

    if (!out)
        throw std::runtime_error(
            "Checkpoint write failed"
        );

    hash_bytes(hash, data, size);
}

inline void read_bytes(
    std::istream& in,
    void* data,
    std::size_t size,
    std::uint64_t& hash)
{
    in.read(
        static_cast<char*>(data),
        static_cast<std::streamsize>(size)
    );

    if (!in)
        throw std::runtime_error(
            "Truncated checkpoint"
        );

    hash_bytes(hash, data, size);
}

template<typename T>
void write_value(
    std::ostream& out,
    const T& value,
    std::uint64_t& hash)
{
    static_assert(std::is_trivially_copyable_v<T>);

    write_bytes(out, &value, sizeof(T), hash);
}

template<typename T>
T read_value(
    std::istream& in,
    std::uint64_t& hash)
{
    static_assert(std::is_trivially_copyable_v<T>);

    T value{};
    read_bytes(in, &value, sizeof(T), hash);

    return value;
}

} // namespace checkpoint_detail

struct CheckpointState {
    std::uint32_t completed_step = 0;
    std::vector<float> populations;
};

inline void save_checkpoint(
    const std::filesystem::path& path,
    const SimulationConfig& config,
    const CheckpointState& state)
{
    using namespace checkpoint_detail;

    config.validate();

    const auto expected_count =
        static_cast<std::uint64_t>(config.cells()) * 9;

    if (state.populations.size() != expected_count)
        throw std::invalid_argument(
            "Invalid checkpoint population count"
        );

    if (state.completed_step >
        static_cast<std::uint32_t>(config.steps))
        throw std::invalid_argument(
            "Invalid checkpoint iteration"
        );

    if (path.empty())
        throw std::invalid_argument(
            "Empty checkpoint path"
        );

    if (!path.parent_path().empty())
        std::filesystem::create_directories(
            path.parent_path()
        );

    auto temporary = path;
    temporary += ".tmp";

    try {
        std::ofstream out(
            temporary,
            std::ios::binary | std::ios::trunc
        );

        if (!out)
            throw std::runtime_error(
                "Cannot open checkpoint"
            );

        std::uint64_t hash = FNV_OFFSET;

        write_bytes(
            out, MAGIC.data(), MAGIC.size(), hash
        );

        write_value(out, VERSION, hash);
        write_value(out, state.completed_step, hash);

        write_value(
            out,
            static_cast<std::uint32_t>(config.nx),
            hash
        );

        write_value(
            out,
            static_cast<std::uint32_t>(config.ny),
            hash
        );

        write_value(out, config.chord, hash);
        write_value(out, config.reynolds, hash);
        write_value(out, config.velocity, hash);
        write_value(out, config.angle_of_attack, hash);

        write_value(out, expected_count, hash);

        write_bytes(
            out,
            state.populations.data(),
            state.populations.size() * sizeof(float),
            hash
        );

        out.write(
            reinterpret_cast<const char*>(&hash),
            sizeof(hash)
        );

        out.flush();

        if (!out)
            throw std::runtime_error(
                "Checkpoint flush failed"
            );

        out.close();

        if (!out)
            throw std::runtime_error(
                "Checkpoint close failed"
            );

        std::filesystem::rename(temporary, path);

    } catch (...) {
        std::error_code error;
        std::filesystem::remove(temporary, error);
        throw;
    }
}

inline CheckpointState load_checkpoint(
    const std::filesystem::path& path,
    const SimulationConfig& config)
{
    using namespace checkpoint_detail;

    config.validate();

    std::ifstream in(path, std::ios::binary);

    if (!in)
        throw std::runtime_error(
            "Cannot read checkpoint"
        );

    std::uint64_t hash = FNV_OFFSET;

    std::array<char, 8> magic{};

    read_bytes(
        in, magic.data(), magic.size(), hash
    );

    if (magic != MAGIC)
        throw std::runtime_error(
            "Invalid checkpoint signature"
        );

    if (read_value<std::uint32_t>(in, hash) != VERSION)
        throw std::runtime_error(
            "Unsupported checkpoint version"
        );

    CheckpointState state;

    state.completed_step =
        read_value<std::uint32_t>(in, hash);

    const auto nx =
        read_value<std::uint32_t>(in, hash);

    const auto ny =
        read_value<std::uint32_t>(in, hash);

    const auto chord = read_value<float>(in, hash);
    const auto reynolds = read_value<float>(in, hash);
    const auto velocity = read_value<float>(in, hash);
    const auto aoa = read_value<float>(in, hash);

    const auto count =
        read_value<std::uint64_t>(in, hash);

    if (nx != static_cast<std::uint32_t>(config.nx) ||
        ny != static_cast<std::uint32_t>(config.ny) ||
        chord != config.chord ||
        reynolds != config.reynolds ||
        velocity != config.velocity ||
        aoa != config.angle_of_attack)
        throw std::runtime_error(
            "Checkpoint configuration mismatch"
        );

    if (state.completed_step >
        static_cast<std::uint32_t>(config.steps))
        throw std::runtime_error(
            "Checkpoint exceeds requested steps"
        );

    const auto expected_count =
        static_cast<std::uint64_t>(config.cells()) * 9;

    if (count != expected_count)
        throw std::runtime_error(
            "Invalid checkpoint population count"
        );

    constexpr std::uint64_t OVERHEAD = 56;

    if (std::filesystem::file_size(path) !=
        OVERHEAD + count * sizeof(float))
        throw std::runtime_error(
            "Invalid checkpoint file size"
        );

    state.populations.resize(
        static_cast<std::size_t>(count)
    );

    read_bytes(
        in,
        state.populations.data(),
        state.populations.size() * sizeof(float),
        hash
    );

    std::uint64_t stored_hash = 0;

    in.read(
        reinterpret_cast<char*>(&stored_hash),
        sizeof(stored_hash)
    );

    if (!in || stored_hash != hash)
        throw std::runtime_error(
            "Checkpoint checksum mismatch"
        );

    return state;
}

} // namespace genesis
