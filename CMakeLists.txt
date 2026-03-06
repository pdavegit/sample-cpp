cmake_minimum_required(VERSION 3.20)
project(CalculatorApp CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -Wall -Wextra -pedantic")

# Add executable
add_executable(calculator src/main.cpp)

# Enable testing
enable_testing()

# Custom targets
add_custom_target(run
    COMMAND ${CMAKE_BINARY_DIR}/calculator
    DEPENDS calculator
    COMMENT "Running calculator application..."
)
