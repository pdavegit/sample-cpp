# C++ Development Container

A complete development environment for C++ projects using VS Code Dev Containers.

## Features

- Ubuntu 22.04 base image
- Build tools: GCC, CMake, Make
- Debugging: GDB, Valgrind
- C++17 standard with strict compiler warnings
- VS Code extensions pre-configured:
  - C/C++ IntelliSense (ms-vscode.cpptools)
  - CMake Tools (ms-vscode.cmake-tools)
  - CMake support (twxs.cmake)

## Quick Start

### Prerequisites

- [Docker](https://www.docker.com/products/docker-desktop)
- [VS Code](https://code.visualstudio.com/)
- [Remote - Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension

### Steps

1. Open the project folder in VS Code
2. Click the "Reopen in Container" button when prompted, or:
   - Press `Ctrl+Shift+P` (Windows/Linux) or `Cmd+Shift+P` (Mac)
   - Type "Reopen in Container" and select it
3. Wait for the container to build (first time only)

## Building

Inside the container:

```bash
# Create build directory
mkdir build && cd build

# Configure with CMake
cmake ..

# Build the project
cmake --build .

# Run the application
./calculator

# Or use the convenience target:
cmake --build . --target run
```

## Project Structure

```
.
├── .devcontainer/
│   ├── devcontainer.json      # Dev container configuration
│   └── Dockerfile             # Container image definition
├── src/
│   └── main.cpp               # Sample calculator application
├── CMakeLists.txt             # CMake build configuration
├── .gitignore                 # Git ignore rules
└── README.md                  # This file
```

## Debugging

The container includes GDB for debugging. Set breakpoints in VS Code and use the Debug features.

## Features of the Sample App

The included `Calculator` class demonstrates:
- Object-oriented C++ design
- Exception handling
- Container usage (std::vector)
- String manipulation
- Standard I/O operations

## Extending the Project

To add more C++ files:

1. Create new `.cpp` files in the `src/` directory
2. Update `CMakeLists.txt` to include them:
   ```cmake
   add_executable(calculator src/main.cpp src/newfile.cpp)
   ```

## Container Customization

Edit `.devcontainer/Dockerfile` to:
- Add additional packages
- Install different compiler versions
- Add additional development tools

Edit `.devcontainer/devcontainer.json` to:
- Add more VS Code extensions
- Configure additional settings
- Add environment variables

## Troubleshooting

**Container won't start:**
- Ensure Docker daemon is running
- Check Docker disk space: `docker system prune`
- Rebuild container: `Ctrl+Shift+P` → "Rebuild Container"

**CMake can't find compiler:**
- Rebuild the container
- Verify Dockerfile has build-essential installed

**IntelliSense not working:**
- Wait for CMake configuration to complete
- Rebuild IntelliSense: `Ctrl+Shift+P` → "C++: Rescan Solutions"
