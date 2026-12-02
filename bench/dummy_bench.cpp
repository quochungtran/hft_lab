#include <benchmark/benchmark.h>

#include <cstdint>

static void BM_Sum(benchmark::State& state) {
    const auto n = static_cast<std::uint64_t>(state.range(0));
    for (auto _ : state) {
        std::uint64_t sum = 0;
        for (std::uint64_t i = 0; i < n; ++i) {
            sum += i;
            benchmark::DoNotOptimize(sum);
        }
    }
}
BENCHMARK(BM_Sum)->Arg(1024);
