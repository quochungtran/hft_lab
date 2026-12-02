include(GoogleTest)

add_executable(hft_tests
    dummy_test.cpp
)
target_link_libraries(hft_tests PRIVATE hft_warnings GTest::gtest_main)

# Registers every TEST() as its own CTest test.
gtest_discover_tests(hft_tests)
