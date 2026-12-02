add_executable(hft_bench
    dummy_bench.cpp
)
target_link_libraries(hft_bench PRIVATE hft_warnings benchmark::benchmark_main)
