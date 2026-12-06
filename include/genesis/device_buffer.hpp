#pragma once

#include "genesis/cuda_error.hpp"

#include <cstddef>
#include <limits>
#include <utility>
#include <stdexcept>
#include <type_traits>

namespace genesis {

template<typename T>
class DeviceBuffer {
    static_assert(std::is_trivially_copyable_v<T>);

public:
    explicit DeviceBuffer(std::size_t count)
        : count_(count)
    {
        if (count_ >
            std::numeric_limits<std::size_t>::max() / sizeof(T)) {
            throw std::overflow_error("Buffer size overflow");
        }

        if (count_ > 0) {
            GENESIS_CUDA_CHECK(
                cudaMalloc(&data_, bytes())
            );
        }
    }

    ~DeviceBuffer() noexcept
    {
        release();
    }

    DeviceBuffer(const DeviceBuffer&) = delete;
    DeviceBuffer& operator=(const DeviceBuffer&) = delete;

    DeviceBuffer(DeviceBuffer&& other) noexcept
        : data_(std::exchange(other.data_, nullptr)),
          count_(std::exchange(other.count_, 0))
    {
    }

    DeviceBuffer& operator=(DeviceBuffer&& other) noexcept
    {
        if (this != &other) {
            release();
            data_ = std::exchange(other.data_, nullptr);
            count_ = std::exchange(other.count_, 0);
        }

        return *this;
    }

    [[nodiscard]] T* data() noexcept
    {
        return data_;
    }

    [[nodiscard]] const T* data() const noexcept
    {
        return data_;
    }

    [[nodiscard]] std::size_t size() const noexcept
    {
        return count_;
    }

    [[nodiscard]] std::size_t bytes() const noexcept
    {
        return count_ * sizeof(T);
    }

    void upload(const T* source, std::size_t count)
    {
        validate(source, count);

        if (count == 0) return;

        GENESIS_CUDA_CHECK(cudaMemcpy(
            data_,
            source,
            count * sizeof(T),
            cudaMemcpyHostToDevice
        ));
    }

    void download(T* destination, std::size_t count) const
    {
        validate(destination, count);

        if (count == 0) return;

        GENESIS_CUDA_CHECK(cudaMemcpy(
            destination,
            data_,
            count * sizeof(T),
            cudaMemcpyDeviceToHost
        ));
    }

private:
    T* data_ = nullptr;
    std::size_t count_ = 0;

    void validate(const T* pointer, std::size_t count) const
    {
        if (count > count_) {
            throw std::out_of_range("Buffer capacity exceeded");
        }

        if (count > 0 && pointer == nullptr) {
            throw std::invalid_argument("Null host pointer");
        }
    }

    void release() noexcept
    {
        if (data_) {
            cudaFree(data_);
        }

        data_ = nullptr;
        count_ = 0;
    }
};

}
