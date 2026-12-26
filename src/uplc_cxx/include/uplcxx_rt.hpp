#pragma once
#include <new>
#include <cstddef>
#include <cstdint>

namespace std {
typedef ::size_t size_t;
}

namespace uplcxx {
void* malloc(std::size_t n);
void free(void* p) noexcept;
void* calloc(std::size_t n, std::size_t sz);
void heap_reset() noexcept;
void run_constructors() noexcept;
}

extern "C" {
void* uplcxx_malloc(size_t n);
void uplcxx_free(void* p) noexcept;
void uplcxx_heap_reset() noexcept;
void uplcxx_run_ctors() noexcept;
}
