# Installation project

Machine: Ubuntu 22.04, AMD Ryzen 5 5600H.
The work is a loop, and every tool belongs to one step of it:

![workflow](images/cpp_plan.png)
---

## Prerequisites

Versions installed on this machine (Ubuntu 22.04.5 LTS, kernel 6.8.0-149). **Minimum** is what the
plan needs; anything newer works.

| Tool | Version installed | Minimum | Category | Used for | Install via |
|---|---|---|---|---|---|
| g++-13 | 13.4.0 | 13 | Build | C++ compiler (GCC) | apt, `ubuntu-toolchain-r` PPA |
| clang++-18 | 18.1.8 | 17 | Build | C++ compiler (LLVM); sanitizers, libFuzzer | `llvm.sh 18 all` |
| cmake | 4.4.5 | 3.25 | Build | Describes the project, generates the build | pipx |
| ninja | 1.10.1 | 1.10 | Build | Runs the build in parallel | apt |
| ccache | 4.5.1 | 4.0 | Build | Compiler cache: fast rebuilds | apt |
| git | 2.34.1 | 2.30 | Build | Version control | apt |
| clangd-18 | 18.1.8 | 17 | Editor | Errors as you type, go-to-definition, autocomplete in VS Code | `llvm.sh 18 all` |
| clang-format-18 | 18.1.8 | 17 | Editor | Automatic code formatting | `llvm.sh 18 all` |
| pre-commit | 4.6.2 | 3.0 | Editor | Runs format and checks on every `git commit` | pipx |
| clang-tidy-18 | 18.1.8 | 17 | Static analysis | Finds bugs and slow patterns in source | `llvm.sh 18 all` |
| cppcheck | 2.7 | 2.7 | Static analysis | Second static analyser | apt |
| ASan / UBSan / TSan | (in the compilers) | — | Runtime checks | Memory errors, undefined behaviour, data races | built into GCC and Clang |
| gdb | 12.1 | 12 | Runtime checks | Debugger | apt |
| gcovr | 5.0 | 5.0 | Testing | Test coverage reports | apt |
| valgrind | 3.18.1 | 3.18 | Runtime checks / profiling | memcheck, callgrind, cachegrind, massif | apt |
| perf | 6.8.12 | match kernel | CPU profiling | Hardware counters, sampling profiler, false sharing | apt `linux-tools-$(uname -r)` |
| FlameGraph | (git) | — | CPU profiling | Turns perf output into flame graphs | `git clone` |
| hotspot | 1.3.0 | 1.3 | CPU profiling | GUI for perf recordings | apt |
| hyperfine | 1.12.0 | 1.12 | CPU profiling | Accurate whole-program timing | apt |
| kcachegrind | 21.12.3 | — | CPU profiling | GUI for callgrind | apt |
| heaptrack + heaptrack_gui | 1.3.0 | 1.3 | Memory profiling | Every allocation: where, how many, how big | apt |
| massif-visualizer | 0.7 | — | Memory profiling | Heap size over time (valgrind massif) | apt |
| python3 | 3.10.12 | 3.10 | Scripts | Plots, notebooks, pre-commit | system |
| GoogleTest, Google Benchmark | (per project) | — | Testing | Unit tests, micro-benchmarks | CMake `FetchContent` |

Kernel setting: `kernel.perf_event_paranoid = 1` (see 1.1).

Re-check all versions any time:

```bash
for t in g++-13 clang++-18 cmake ninja ccache git clangd-18 clang-format-18 pre-commit clang-tidy-18 \
         cppcheck gdb gcovr valgrind perf hotspot hyperfine heaptrack python3; do
  printf "%-16s %s\n" "$t" "$($t --version 2>&1 | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)"
done
```

---

## Install, step by step

### 1.1 Allow perf to read CPU counters

```bash
sudo sysctl kernel.perf_event_paranoid=1
echo 'kernel.perf_event_paranoid = 1' | sudo tee /etc/sysctl.d/99-perf.conf
```

- The kernel decides how much a normal (non-root) user may profile. Ubuntu's default, **4**, blocks
  everything, so `perf` refused to run.
- **1** allows profiling your own programs, including hardware counters (cycles, cache misses), but
  not the kernel.
- `sysctl` changes it now; the file in `/etc/sysctl.d/` makes it survive a reboot.
- Check: `cat /proc/sys/kernel/perf_event_paranoid` should print `1`.

### 1.2 GCC 13

```bash
sudo add-apt-repository -y ppa:ubuntu-toolchain-r/test
sudo apt update && sudo apt install -y g++-13
```

- Ubuntu 22.04 ships GCC 11, which lacks some C++20/23 library features (`std::format`, `std::print`,
  better `std::ranges`).
- A **PPA** is an extra package repository. This one is maintained by the Ubuntu toolchain team.
- It installs alongside GCC 11, as `g++-13`. Plain `g++` is still 11.
- Check: `g++-13 --version`.

### 1.3 LLVM 18 (clang, clang-tidy, clang-format, clangd)

```bash
wget -qO /tmp/llvm.sh https://apt.llvm.org/llvm.sh
sudo bash /tmp/llvm.sh 18 all
```

- `llvm.sh` is the official LLVM script: it adds the LLVM package repository and installs version 18.
- `all` means: also install the extra tools (clang-tidy, clang-format, clangd, libFuzzer, lld...).
- Tools get a version suffix: `clang++-18`, `clang-tidy-18`, `clang-format-18`, `clangd-18`.
- Check: `clang++-18 --version`.

Optional, to type `clang-format` instead of `clang-format-18`:

```bash
sudo update-alternatives --install /usr/bin/clang-format clang-format /usr/bin/clang-format-18 100
sudo update-alternatives --install /usr/bin/clang-tidy   clang-tidy   /usr/bin/clang-tidy-18   100
sudo update-alternatives --install /usr/bin/clangd       clangd       /usr/bin/clangd-18       100
```

### 1.4 The rest from apt

```bash
sudo apt install -y ccache cppcheck gcovr heaptrack heaptrack-gui kcachegrind \
                    massif-visualizer hotspot hyperfine pipx linux-tools-$(uname -r)
```

`linux-tools-$(uname -r)` is `perf` built for your exact kernel version (`uname -r` prints it).
Every other package is explained in Part 2.

### 1.5 Python tools: pre-commit and a newer CMake

```bash
pipx ensurepath
pipx install pre-commit
pipx install cmake
```

- **pipx** installs Python command-line tools, each in its own isolated environment, so they don't
  clash with each other or with system Python.
- `ensurepath` adds `~/.local/bin` to your `PATH`. Open a new terminal afterwards.
- Ubuntu's CMake is 3.22; this gives a current one (4.x). Check: `which cmake` should print
  `~/.local/bin/cmake`.

### 1.6 FlameGraph scripts

```bash
git clone https://github.com/brendangregg/FlameGraph ~/tools/FlameGraph
```

Perl scripts by Brendan Gregg that turn `perf` output into an interactive SVG. Nothing to build.

### 1.7 Check everything at once

```bash
cat /proc/sys/kernel/perf_event_paranoid          # 1
for t in g++-13 clang++-18 clang-tidy-18 clang-format-18 clangd-18 ccache cppcheck gcovr \
         heaptrack heaptrack_gui kcachegrind massif-visualizer hotspot hyperfine pre-commit perf cmake; do
  printf "%-18s " "$t"; command -v "$t" >/dev/null && echo ok || echo MISSING
done
ls ~/tools/FlameGraph/flamegraph.pl
```

---

## Part 2. Each tool: what it is, when to use it, how to try it

### Writing code

#### clangd
- **What:** a language server. Your editor (VS Code, Neovim, CLion...) asks it about your code and
  shows errors as you type, go-to-definition, find-references, autocomplete, and clang-tidy warnings inline.
- **Needs:** `compile_commands.json` (CMake writes it with `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`),
  so it knows your flags and include paths. Without it, clangd guesses and shows false errors.
- **VS Code:** install the "clangd" extension, disable Microsoft's C++ IntelliSense, set
  `clangd.path` to `clangd-18`.
- **When:** always, from week 1.

#### clang-format
- **What:** rewrites your source files into a consistent style. Rules live in `.clang-format`.
- **Why:** nobody argues about style, diffs only show real changes, CI can enforce it.
- **Try:** `clang-format-18 -dump-config -style=Google > .clang-format`, edit it, then
  `clang-format-18 -i file.cpp`.
- **When:** always; automatically through pre-commit.

#### pre-commit
- **What:** runs checks every time you `git commit`. If a check fails or changes a file, the commit
  stops so you can look.
- **Config:** `.pre-commit-config.yaml`. Activate once per repo with `pre-commit install`.
- **Try:** `pre-commit run --all-files`.
- **When:** from week 1.

### Building

#### g++-13 and clang++-18
- **What:** the two main C++ compilers on Linux.
- **Why both:** each gives different warnings and catches different bugs; code that builds cleanly
  on both is more portable; some sanitizers and libFuzzer work best with clang.
- **How CMake picks one:** `CXX=clang++-18 cmake ...`, or `CMAKE_CXX_COMPILER` in a preset.

#### cmake
- **What:** describes your project (targets, dependencies, flags) and *generates* a build system
  (Ninja), which then calls the compiler. It doesn't compile anything itself.
- **The two commands:** `cmake -S . -B build -G Ninja` (configure), then `cmake --build build` (build).
- **Presets** (`CMakePresets.json`) give each configuration a name: `cmake --preset asan`.
- **When:** always. Lesson 1 covers it properly.

#### ninja
- **What:** the build runner CMake generates for. Fast and runs jobs in parallel. You rarely call it directly.

#### ccache
- **What:** a compiler cache. Same file + same flags as before -> returns the stored result instantly.
- **Why:** switching branches or presets often rebuilds unchanged files; with ccache that's near-instant.
- **How:** `-DCMAKE_CXX_COMPILER_LAUNCHER=ccache` (put it in your presets).
- **Check it works:** `ccache -s` shows hits and misses.

### Checking correctness without running (static analysis)

#### clang-tidy
- **What:** reads your code with the real compiler front-end and reports bugs, performance problems
  and outdated patterns. Some warnings come with automatic fixes (`--fix`).
- **Examples it catches:** an unnecessary copy of a `std::string` argument (`performance-unnecessary-value-param`),
  a missing `override`, a narrowing conversion, a use-after-move.
- **Config:** `.clang-tidy` lists which checks are on.
- **Try:** `clang-tidy-18 -p build src/file.cpp` (`-p` points to the folder with `compile_commands.json`).
- **When:** from week 1, and in CI.

#### cppcheck
- **What:** a different static analyser with its own engine; finds things clang-tidy misses and vice versa.
- **Try:** `cppcheck --project=build/compile_commands.json --enable=all`.
- **When:** from week 2, in CI.

#### Compiler warnings
- Not a separate tool, but the cheapest static analysis there is. `-Wall -Wextra -Wpedantic -Wshadow
  -Wconversion ...`, and `-Werror` in CI so warnings can't pile up.

### Checking correctness by running (dynamic analysis)

#### Sanitizers: ASan, UBSan, TSan
- **What:** extra checks the compiler inserts into your program. Nothing to install; you enable them with flags.
- **ASan** (`-fsanitize=address`): out-of-bounds reads/writes, use-after-free, double free, leaks.
  About 2x slower.
- **UBSan** (`-fsanitize=undefined`): signed overflow, misaligned pointers, invalid shifts, null dereference.
- **TSan** (`-fsanitize=thread`): data races between threads. 5-15x slower. Can't be combined with ASan,
  hence a separate preset.
- **Always add** `-g -fno-omit-frame-pointer` so reports show file and line.
- **When:** ASan/UBSan from week 1; TSan from week 11 (and the Williams exercises).

#### valgrind (memcheck, callgrind, cachegrind, massif)
- **What:** runs your program on a simulated CPU, which lets it observe everything. 20-100x slower.
- **memcheck** (default): memory errors, like ASan but without recompiling.
- **callgrind**: exact instruction counts per function -> view in **kcachegrind**.
- **cachegrind**: simulated cache misses per source line.
- **massif**: heap size over time -> view in **massif-visualizer**.

#### gcovr (coverage)
- **What:** shows which lines and branches your tests ran. Untested code is code you haven't checked.
- **How:** build with `--coverage`, run the tests, then `gcovr -r . --html-details -o coverage.html`.
- **When:** from week 2.

### Measuring speed (CPU profiling)

#### perf
The main tool for the whole plan. It uses the CPU's **hardware performance counters**.

- `perf stat ./prog`: *how* the program runs. Counts events for the whole run:
  - `cycles`, `instructions` -> **IPC** (instructions per cycle). Above 2 is good, below 1 usually
    means the CPU is waiting on memory or recovering from mispredicted branches.
  - `cache-misses`: data not found in cache, so the CPU had to wait for memory.
  - `branch-misses`: the CPU guessed an `if` wrong and threw work away.
- `perf record -g ./prog` then `perf report`: *where* the time goes. It samples the program
  thousands of times a second and records the call stack each time.
- `perf annotate`: the same, down to individual assembly instructions.
- `perf c2c`: finds **false sharing** (two threads fighting over one cache line). Week 12.
- **Build for profiling:** `-O2 -g -fno-omit-frame-pointer` (your `profile` preset). Optimised,
  but with symbols and readable stacks.
- **Try now:** `perf stat -e cycles,instructions,cache-misses,branch-misses ls -R /usr/include > /dev/null`

#### FlameGraph scripts
- **What:** turn a `perf record` into a picture. Each box is a function, the y-axis is the call stack,
  and **width = time spent**. Look for wide boxes near the top.
- **How:**
  ```bash
  perf record -g ./prog
  perf script | ~/tools/FlameGraph/stackcollapse-perf.pl | ~/tools/FlameGraph/flamegraph.pl > flame.svg
  ```
  Open `flame.svg` in a browser; click to zoom.

#### hotspot
- **What:** a GUI for `perf record` data: flame graph, caller/callee tables and source code in one window.
  Easier than the command line when starting out.
- **How:** `perf record -g ./prog` then `hotspot perf.data`.

#### hyperfine
- **What:** times a whole command many times and reports mean ± deviation, so you know whether a
  difference is real or noise.
- **Try:** `hyperfine 'ls -R /usr/include' 'find /usr/include'`.

#### Google Benchmark (installed later, per project, by CMake)
- **What:** a library for micro-benchmarks: times one function many times with statistics.
  Comes in through CMake `FetchContent` in week 1, not apt.

### Measuring memory

#### heaptrack + heaptrack_gui
- **What:** records every `malloc`/`new`: where it came from, how many, how big, and leaks.
- **Why for this project:** in week 8 you prove the order book allocates **zero** times per message.
- **How:** `heaptrack ./prog`, then `heaptrack_gui heaptrack.prog.*.zst`.

#### massif-visualizer
- **What:** a graph of heap size over time from `valgrind --tool=massif`. Use it to answer "why
  does memory keep growing?"

---
