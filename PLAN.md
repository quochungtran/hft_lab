# HFT C++ Lab: concrete 30-week plan (low-latency C++ and quant dev)

Based on the *HFT C++ Field Guide* (5 projects), built as **one repo** whose capstone is a mini
trading simulator with a pre-trade risk gateway.

**Target roles:** low-latency C++ developer (HFT, prop trading, market making) and quant developer
(banks, funds, brokers, trading-software firms).

About **13 h/week**:

| Every week | Hours |
|---|---|
| Build (code + tests) | 6 |
| Algorithms track (3 problems, see below) | 2 |
| Read / watch | 2 |
| Probability + mental maths track (see below) | 1 |
| Measure + write up (README / docs) | 1 |
| Interview practice (explain this week's topic out loud, 1–2 questions) | 1 |

If a week goes badly, skip the reading. Never skip the build or the algorithms track.

## Parallel tracks (every week, from week 1)

### Algorithms and data structures (2 h/week)

Most firms start with an algorithms coding round before looking at your project.

- 3 problems a week from the **NeetCode 150** list, solved **in C++**, timed (aim for 25 min on mediums)
- Keep `interview/algorithms.md`: problem, pattern, what you got wrong. Redo the misses a month later.
- Order of topics:

| Weeks | Topics |
|---|---|
| 1–6 | Arrays and hashing, two pointers, sliding window, stack |
| 7–12 | Binary search, linked lists, trees |
| 13–20 | Heaps / priority queues, tries, graphs, backtracking |
| 21–30 | Dynamic programming, greedy, intervals, bit manipulation; then a second pass on misses |

- From week 10: one timed mock interview a month (a friend, Claude, or an online platform)

### Williams, *C++ Concurrency in Action* (2nd ed.), read from week 1

Uses ~1.5 h of the weekly 2 h reading slot (the other 0.5 h goes to that week's listed reading,
e.g. Harris). Each chapter has a small exercise in `playground/williams/`, built with the `tsan`
preset. By week 11 the queue project becomes a review, not new material.

| Weeks | Chapter | Exercise |
|---|---|---|
| 1–2 | 1–2: hello concurrency, managing threads | Launch N `std::jthread`s; pass arguments by value vs `std::ref`; show what happens if a `std::thread` is never joined |
| 3–4 | 3: sharing data between threads | Write a data race on purpose, see TSan report it, fix it with `std::mutex` + `std::scoped_lock`; cause a deadlock, fix it with lock ordering |
| 5–6 | 4: synchronising operations | Blocking bounded queue with `std::condition_variable` (this becomes your week 11 mutex baseline); `std::future` / `std::promise` |
| 7–9 | 5: memory model and atomics (read twice) | Message passing with `relaxed` vs `acquire/release`; write down which outcomes each ordering allows; `std::atomic_flag` spinlock |
| 10 | 6: lock-based data structures | Thread-safe queue with fine-grained locking (head and tail locks) |
| 11–12 | 7: lock-free data structures | Lock-free stack; reproduce or explain the ABA problem; compare with your SPSC queue |
| 13–14 | 8: designing concurrent code | Write 1 page: how work is split across threads in your capstone, and why |
| 15–16 | 11: testing and debugging | Apply its advice to your stress tests and TSan setup |
| Later | 9–10: thread pools, parallel algorithms | Optional; less used on low-latency hot paths |

### Probability and mental maths (1 h/week)

Market makers test this even for developer roles; quant-dev interviews often do too.

- Weeks 1–12: Xinfeng Zhou, *A Practical Guide to Quantitative Finance Interviews*: probability
  and brain-teaser chapters, a few problems a week
- Weeks 13–24: Mosteller, *Fifty Challenging Problems in Probability*; expected value, conditional
  probability, Bayes, basic statistics (mean, variance, correlation, regression)
- Every week: 10 minutes of mental arithmetic, 3 times (e.g. Zetamac). Track your score.
- Keep `interview/probability.md` the same way as the algorithms log.

Rules:

- I write all the code. Claude reviews, gives hints, and explains profiler output.
- A week is done only when its **Done when** line is true.
- Every component is done only when: tests pass under ASan and TSan, its benchmark numbers are
  in its README, it has one perf artifact (flame graph or `perf stat`), and a short write-up of
  "what I tried, what helped, what didn't".
- Keep the old `risk-gateway` repo as is. Don't copy from it.

## Repo layout (create in week 1)

```
hft-lab/
  common/    timer (rdtsc), latency histogram, CPU pinning, types
  feed/      Project 1: NASDAQ ITCH 5.0 parser
  book/      Project 2: order book
  queue/     Project 3: SPSC queue
  log/       Project 4: async logger
  risk/      capstone: pre-trade risk gateway
  sim/       Project 5: replay -> book -> signal -> risk -> router -> sim exchange
  bench/     Google Benchmark targets
  tests/     GoogleTest
  scripts/   plotting (Python + matplotlib), perf helpers
  playground/williams/  one small program per Williams chapter
  docs/      design notes, results, bottlenecks.md, self-assessment.md
  analysis/  Python notebooks (quant-dev side)
  interview/ algorithms.md, probability.md, applications.md
```

---

## Phase 0. Setup and gap analysis (weeks 1–2)

### Week 1. Toolchain and skeleton
- [ ] `sudo sysctl kernel.perf_event_paranoid=1` and make it permanent in `/etc/sysctl.d/99-perf.conf`
- [ ] Install GCC 13 (`ppa:ubuntu-toolchain-r/test`), `hyperfine`, `heaptrack`, FlameGraph scripts
- [ ] CMake presets: `debug`, `release`, `profile` (`-O2 -g -fno-omit-frame-pointer`), `asan`, `tsan`
- [ ] GoogleTest + Google Benchmark via `FetchContent`; one dummy test and one dummy benchmark
- [ ] Install LLVM 18 (see **Tooling**): `clang-format`, `clang-tidy`, `clangd`; set up `clangd` in your editor
- [ ] `.clang-format`, `.clang-tidy` (start with `bugprone-*`, `performance-*`, `modernize-*`,
      `cppcoreguidelines-*`, `readability-*`; disable checks only with a written reason)
- [ ] Warnings target: `-Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wsign-conversion -Wnon-virtual-dtor -Wold-style-cast`
- [ ] `CMAKE_EXPORT_COMPILE_COMMANDS=ON` (needed by clangd and clang-tidy); `ccache` as compiler launcher
- [ ] `pre-commit` hooks: clang-format, trailing whitespace, large-file check
- [ ] GitHub Actions: GCC + Clang, ASan/UBSan, TSan, `-Werror`, clang-format check, clang-tidy
- [ ] `docs/self-assessment.md`: score each guide checklist question (bottom of this file) 0/1/2
- Read: Harris, *Trading and Exchanges*, Part I
- **Done when:** CI is green on all presets, clang-tidy reports zero warnings, and the self-assessment is written.

### Week 2. `common/`: measuring time
- [ ] `rdtsc` timer with TSC frequency calibration against `steady_clock`
- [ ] Log-linear latency histogram (HdrHistogram-style): O(1) record, p50/p99/p99.9/max
- [ ] `pin_thread(cpu)` helper using `pthread_setaffinity_np`
- [ ] Benchmark: cost of `rdtsc`, `rdtscp`, `steady_clock::now()`
- Read: *CS:APP*, memory hierarchy chapter
- **Done when:** you can say in nanoseconds what each clock call costs on your machine.

---

## Phase 1. Project 1: market data feed parser (weeks 3–6)

The guide suggests JSON from a public API. Use **NASDAQ ITCH 5.0 sample files** instead: real
exchange data, binary like real feeds, and replayed from disk so you measure your code, not your
internet. (Sample files are on NASDAQ's public ITCH page, `emi.nasdaq.com/ITCH`; a day is several GB.)

### Week 3. Spec and message types
- [ ] Download one sample day; read the ITCH 5.0 spec
- [ ] Structs for: System Event `S`, Stock Directory `R`, Add `A`, Add with MPID `F`, Executed `E`,
      Executed with Price `C`, Cancel `X`, Delete `D`, Replace `U`, Trade `P`
- [ ] Big-endian decoding with `std::byteswap` / `__builtin_bswap*`; read fields with `std::memcpy`
      or `std::bit_cast`, never `reinterpret_cast` (learn *why*: strict aliasing, alignment)
- [ ] Unit tests built from hand-written byte arrays
- **Done when:** every message type decodes correctly in tests.

### Week 4. Zero-copy parser
- [ ] `mmap` the file, walk the 2-byte length-prefixed frames
- [ ] Dispatch with a `switch` on message type into a **template handler** (no virtual calls)
- [ ] Stats handler: count per message type, per symbol
- [ ] Run on the full day; check the counts are plausible
- **Done when:** a full day parses with no errors and prints per-type counts.

### Week 5. Measure and optimise
- [ ] Throughput (msgs/s, single core) with `hyperfine` and an internal counter. Guide target: ≥ 1M msg/s
      (you should beat it by a wide margin; record what you actually get)
- [ ] Per-message latency histogram with `rdtsc`
- [ ] `perf stat` (IPC, branch misses, cache misses), `perf record` + flame graph
- [ ] Look at the hot loop's assembly on Compiler Explorer (Godbolt)
- [ ] Try 2 optimisations, keep only what the numbers support
- Read: Agner Fog, *Optimizing Software in C++* (free)
- **Done when:** before/after table with throughput, p99 and IPC.

### Week 6. Write-up
- [ ] `feed/README.md`: design, numbers, flame graph, what didn't help
- [ ] Watch: Carl Cook, *When a Microsecond Is an Eternity* (CppCon 2017)
- Finance: order types (limit, market, IOC, FOK); what each ITCH message means for the book
- **Done when:** someone else could reproduce your numbers from the README.

---

## Phase 2. Project 2: order book (weeks 7–10)

### Week 7. Naive book (the baseline)
- [ ] `std::map<Price, Level>` per side + `std::unordered_map<OrderId, Order>`
- [ ] Apply Add / Execute / Cancel / Delete / Replace from the ITCH stream, for all symbols
- [ ] Invariant tests: no negative quantities, level totals = sum of orders, deleted orders gone
- [ ] Print top of book for one symbol (e.g. AAPL) at a few timestamps
- Finance: Harris, chapters on order-driven markets and price-time priority
- **Done when:** the full day replays with all invariants holding.

### Week 8. Fast book
- [ ] **Memory pool** for orders (fixed-size free list), no `new` on the hot path
- [ ] Your own open-addressing hash map for `OrderId -> order index`
- [ ] Price levels as an array indexed by tick offset around a base price (or a sorted vector;
      try both if time allows); O(1) best bid/ask
- [ ] Same invariant tests as week 7, plus: fast book == naive book after every message (differential test)
- **Done when:** the differential test passes on the full day.

### Week 9. Measure
- [ ] Update latency p50/p99/p99.9, naive vs fast. Guide target: **p99 < 500 ns**
- [ ] SoA vs AoS experiment for the order storage; `perf stat -e cache-misses`
- [ ] Prove zero heap allocations in the hot path (`heaptrack`, or a counting `operator new` in a test)
- **Done when:** naive vs fast vs SoA table, with cache-miss numbers explaining the differences.

### Week 10. Write-up
- [ ] `book/README.md`, flame graphs, the memory pool design note
- [ ] **Quant-dev notebook** `analysis/microstructure.ipynb` (Python, pandas, matplotlib), using your
      parser's output: spread and depth through the trading day, order lifetime (time until fill or
      cancel), cancel-to-trade ratio, for a few symbols. Export the book's output to CSV or Parquet from C++.
- Read: Donadio, Ghosh, Rossier, *Developing High-Frequency Trading Systems*, order book chapters
- Read: Wes McKinney, *Python for Data Analysis* (as needed for the notebook)
- **Done when:** you can explain out loud why the fast book is fast, using your own numbers, and the
  notebook shows at least 3 charts with one sentence of interpretation each.

---

## Phase 3. Project 3: lock-free SPSC queue (weeks 11–13)

### Week 11. Baselines and correctness
- [ ] Mutex + `std::queue` (baseline)
- [ ] SPSC ring with `seq_cst` atomics; power-of-two capacity
- [ ] Stress test: producer sends sequence numbers 0..N, consumer checks none are lost or reordered; run under TSan
- Read: Williams, *C++ Concurrency in Action*, ch. 5 (memory model)
- **Done when:** the stress test passes 100 runs under TSan.

### Week 12. Optimise and measure
- [ ] acquire/release ordering, then cached head/tail indices, then cache-line padding
- [ ] Benchmarks: throughput, and ping-pong round-trip latency distribution
- [ ] Pinned vs unpinned threads (`taskset`, your `pin_thread`)
- [ ] Remove the padding on purpose and find the false sharing with `perf c2c` (fallback: `perf mem` or cachegrind)
- [ ] Plot latency distributions for every version with `scripts/plot.py`
- Read: Williams ch. 7 (lock-free), LMAX Disruptor paper, Drepper sections 3 and 6
- **Done when:** one chart shows mutex vs seq_cst vs acq/rel vs cached vs padded.

### Week 13. Write-up
- [ ] `queue/README.md` with the chart and the `perf c2c` evidence
- [ ] Watch: David Gross, *Trading at Light Speed* (CppCon 2022)
- **Done when:** you can implement the SPSC queue on a whiteboard in 15 minutes (interview practice).

### Milestone: start applying (end of week 13)

Don't wait for the capstone. Parser + order book + queue, each with numbers, is already a strong portfolio.

- [ ] Push the repo public; root README links the 3 finished components with their headline numbers
- [ ] CV v1: projects first, numbers first
- [ ] Apply to 5–10 roles a month from here on; list them in `interview/applications.md` (firm, role, date, stage)
- [ ] Check when graduate / internship recruiting opens for your target firms (often late summer and
      autumn, a year before the start date) and put the dates in your calendar
- [ ] Publish blog post 1 (e.g. the ITCH parser or `perf c2c` false sharing); use it to contact
      engineers at target firms on LinkedIn or at meetups
- Targets: HFT / prop firms and market makers; bank electronic-trading and quant-dev teams;
  exchanges; trading-software vendors (more openings, more willing to hire less experience)

---

## Phase 4. Project 4: async logger (weeks 14–15)

### Week 14. Build
- [ ] Hot-path side: write a fixed-size binary record (timestamp, format-string pointer, raw args) into your SPSC queue. No formatting on the hot path.
- [ ] Background thread: formats and writes to file
- [ ] Decide and document what happens when the queue is full (drop and count, or block) and why
- [ ] Baseline: synchronous logger (`fprintf` + `fflush`)
- **Done when:** both loggers produce identical output for the same log calls.

### Week 15. Measure
- [ ] Cost per log call, p50/p99/p99.9: async vs sync, idle vs under load
- [ ] Flame graph of the hot thread showing logging is gone from it
- [ ] `log/README.md`
- **Done when:** a table shows hot-path cost for async vs sync.

---

## Phase 5. Project 5: mini trading simulator, the capstone (weeks 16–20)

```
feed thread:   ITCH replay -> parser -> order book -> signal -> risk gateway -> order router
                                                                                 | SPSC
exchange thread:                                    simulated exchange (fills, acks)
                                                                                 | SPSC
back to feed thread: fills/acks update positions in the risk gateway
logger thread: everything, via the async logger
```

### Week 16. Wire it together
- [ ] One pinned thread runs parser + book + signal + risk + router (no queue between them, as in real systems)
- [ ] Simulated exchange on its own thread, connected by SPSC queues both ways
- [ ] Async logger on its own thread
- **Done when:** a full day replays end to end with orders flowing.

### Week 17. Risk gateway
- [ ] Checks: kill switch, invalid order, max quantity, max notional (128-bit), price band vs the
      book's mid, position limit, rate limit (integer token bucket)
- [ ] Track open-order exposure and filled position separately; acks/fills/cancels update them
- [ ] Tests for every reject reason and every lifecycle transition
- Finance: SEC Rule 15c3-5, MiFID II RTS 6; Barry Johnson, *Algorithmic Trading and DMA*, pre-trade risk chapters; Knight Capital (2012) case study
- **Done when:** every reject reason has a test, and exposure goes back to zero when all orders are filled or cancelled.

### Week 18. Signal and exchange model
- [ ] Simple signal, e.g. order-book imbalance -> send an IOC order. It doesn't need to make money.
- [ ] Exchange model: fill if the order crosses the book, with a configurable latency
- [ ] Track realized and unrealized PnL (only as a sanity check)
- **Done when:** fills, rejects and PnL are logged and add up.

### Week 19. End-to-end latency and tuning
- [ ] Tick-to-order latency: `rdtsc` at message parse -> `rdtsc` at order send. Guide target: **< 1 µs**
- [ ] Tune: pinning, busy-poll, `isolcpus`, IRQ affinity, governor; measure each change separately
- [ ] `docs/bottlenecks.md`: for each one, symptom, measurement, root cause, fix, before/after
- **Done when:** at least 3 bottlenecks are documented with numbers. This file is your main interview story.

### Week 20. Networking
- [ ] Replay the feed over UDP multicast on localhost; receive with `epoll` and with busy `recv`
- [ ] Measure the latency the network path adds
- [ ] Read about kernel bypass (DPDK, OpenOnload): what it removes and why. Don't build it.
- Read: Gregg, *Systems Performance*, CPU and network chapters
- **Done when:** you can explain where the extra latency comes from and what kernel bypass would remove.

---

## Phase 6. Polish (weeks 21–22)

- [ ] Root README. **Numbers in the first paragraph.** Then: diagram, results table, hardware specs,
      OS settings (isolcpus, IRQ affinity, governor), benchmark methodology, one-command build, limitations
- [ ] One README per component (already written), linked from the root
- [ ] Clean git history: small commits, one feature each
- [ ] 1–2 blog posts (e.g. "Finding false sharing with perf c2c", "Building an order book from ITCH")
- **Done when:** a friend can clone, build and reproduce one benchmark with only the README.

## Phase 6b. Optional: back-end + dashboard (weeks 23–26)

Worth it for general SWE roles; low value for HFT interviews. Skip it if you're behind schedule.
The C++ hot path must never wait on any of this: the simulator sends stats and events over
a separate thread and drops them (and counts the drops) if the back-end is slow.

```
C++ simulator --TCP, JSON lines--> Go back-end --> Postgres (limits, rejects audit)
                                       |
                                       +--> REST /api/*  +  WebSocket /ws --> React dashboard
```

### Week 23. Protocol + Go ingest
- [ ] `docs/protocol.md`: message types (stats, reject, fill, set_limits), one JSON object per line
- [ ] C++ side: network thread reads from an SPSC queue and writes to a TCP socket
- [ ] Go: TCP server that parses lines into structs; reconnect handling; tests with `go test -race`
- Read: Donovan & Kernighan, *The Go Programming Language* (ch. 1–8)
- **Done when:** the Go server prints live stats from the running simulator.

### Week 24. Storage + REST
- [ ] Postgres schema: accounts, limits, rejects (with timestamps and reason)
- [ ] REST: `GET/PUT /api/limits/{account}`, `GET /api/rejects?limit=N`, `POST /api/kill/{account}`
- [ ] Limit changes are pushed to the C++ engine; Postgres is the source of truth
- [ ] Batch-insert rejects so a reject storm doesn't overload the database
- Read: Alex Edwards, *Let's Go*; Kleppmann, *Designing Data-Intensive Applications*, ch. 1–3
- **Done when:** changing a limit with `curl` changes what the engine rejects.

### Week 25. Live dashboard
- [ ] WebSocket hub in Go that fans out stats to all browsers
- [ ] React + TypeScript (Vite): throughput and latency charts, reject feed, reject reasons
- Read: react.dev (the official "Learn" section)
- **Done when:** the dashboard updates live while a full ITCH day replays.

### Week 26. Controls + packaging
- [ ] Limits editor and kill-switch button in the dashboard
- [ ] `docker compose up` starts simulator + back-end + Postgres + dashboard
- [ ] CI for Go (`gofmt`, `go vet`, `go test -race`) and web (`tsc`, build)
- [ ] Screenshot or GIF at the top of the root README
- **Done when:** a fresh clone runs the whole demo with one command.

## Phase 7. Interview push (weeks 27–30)

You've been applying since week 13; this phase is the full-time push.

- [ ] Redo `docs/self-assessment.md`: every question should be a YES backed by your repo
- [ ] Algorithms: second pass on every problem in `interview/algorithms.md` you got wrong
- [ ] Probability: timed sets of 5 problems; mental maths score trending up
- [ ] Question bank, practiced out loud:
  - C++: value categories, move semantics, RAII, smart pointers, templates, UB, allocators, atomics
  - Systems: context switch, virtual memory, TLB, caches, page faults, syscalls
  - Performance: optimise a slow snippet 5–10x, explain cache misses and branch mispredictions
  - Design: low-latency market data pipeline; lock-free logger; your capstone
  - Domain: order types, bid/ask spread, latency budget, where jitter comes from, kernel bypass
- [ ] 20 mock interviews (with friends, Claude, or online platforms)
- [ ] CV: projects at the top, numbers first; link the repo
- [ ] CV final version; reach 30+ applications in total (counting those since week 13).
      If you're early in your career, include graduate programmes (several large market makers run them).

---

## Reading list (in order of use)

| When | Resource |
|---|---|
| W1 | Harris, *Trading and Exchanges*, Part I |
| W2 | *CS:APP* (Bryant & O'Hallaron), memory hierarchy |
| W5 | Agner Fog, *Optimizing Software in C++*; Compiler Explorer |
| W6 | Carl Cook, *When a Microsecond Is an Eternity* (CppCon 2017) |
| W7 | Harris, order-driven markets and price-time priority |
| W10 | Donadio, Ghosh, Rossier, *Developing High-Frequency Trading Systems* |
| W11–12 | Williams, *C++ Concurrency in Action*, ch. 5 and 7; LMAX Disruptor paper; Drepper, *What Every Programmer Should Know About Memory* |
| W13 | David Gross, *Trading at Light Speed* (CppCon 2022) |
| W17 | SEC 15c3-5; MiFID II RTS 6; Barry Johnson, *Algorithmic Trading and DMA* |
| W20 | Brendan Gregg, *Systems Performance* (2nd ed.) |
| Any time | Bakhvalov, *Performance Analysis and Tuning on Modern CPUs* (free); Silahian, *C++ High Performance for Financial Systems* |
| W1–12 (track) | Xinfeng Zhou, *A Practical Guide to Quantitative Finance Interviews* |
| W13–24 (track) | Mosteller, *Fifty Challenging Problems in Probability* |
| W1–30 (track) | NeetCode 150 list, in C++ |
| W10 | Wes McKinney, *Python for Data Analysis* |
| Later (quant) | Cartea, Jaimungal & Penalva, *Algorithmic and High-Frequency Trading* |

## Self-assessment checklist (from the guide)

Score 0/1/2 in week 1, aim for all 2 by the start of Phase 7. Each should point to something in your repo.

- [ ] I can explain cache lines, false sharing, and how to measure cache misses -> `queue/`, week 12
- [ ] I have written a custom allocator or memory pool -> `book/`, week 8
- [ ] I understand acquire/release and can implement a lock-free queue -> `queue/`, weeks 11–12
- [ ] I can read a flame graph and find hot spots -> every component
- [ ] I know what an ITCH or FAST message looks like -> `feed/`, weeks 3–4
- [ ] I can describe bid/ask spread, order types, and what makes a market -> weeks 1, 6, 7
- [ ] I have 2+ projects on GitHub with documented latency benchmarks -> 5 component READMEs
- [ ] I can walk through a design for a low-latency market data pipeline -> capstone, weeks 16–20
- [ ] I can explain what CPU affinity and interrupt coalescing do for latency -> week 19
- [ ] I can discuss a performance bug I found, root-caused and fixed -> `docs/bottlenecks.md`

## Tooling

### Install (Ubuntu 22.04)

```bash
# LLVM 18: clang, clang-tidy, clang-format, clangd, llvm-cov, libFuzzer
wget https://apt.llvm.org/llvm.sh && chmod +x llvm.sh && sudo ./llvm.sh 18 all
sudo apt install ccache cppcheck gcovr heaptrack heaptrack-gui valgrind kcachegrind \
                 massif-visualizer hotspot hyperfine linux-tools-$(uname -r)
pipx install pre-commit        # or: pip install --user pre-commit
git clone https://github.com/brendangregg/FlameGraph ~/tools/FlameGraph
# Optional: AMD uProf (AMD's profiler for your Ryzen; download from amd.com), Tracy profiler
```

### What each tool is for, and when it comes in

| Category | Tool | Use it for | First used |
|---|---|---|---|
| **CPU profiling** | `perf stat` | Counters: IPC, cache misses, branch misses | W2 |
| | `perf record` / `report` / `annotate` | Sampling profiler: hot functions and instructions | W5 |
| | FlameGraph scripts, **Hotspot** (GUI for perf) | Visualise where time goes | W5 |
| | Google Benchmark | Micro-benchmarks with statistics | W1 |
| | `hyperfine` | Whole-program timing, compare runs | W5 |
| | Compiler Explorer (Godbolt) | Read the assembly the compiler produced | W5 |
| | `valgrind --tool=callgrind` + KCachegrind | Exact call counts and instruction costs (slow, but deterministic) | W9 |
| | AMD uProf (optional) | AMD-specific hardware events on your Ryzen | W12 |
| | Tracy (optional) | Instrumented timeline across threads | W16 |
| **Memory / cache** | `perf mem`, `perf c2c` | Memory access latency, false sharing | W12 |
| | `valgrind --tool=cachegrind` | Simulated cache misses per line of code | W9 |
| **Memory usage** | **heaptrack** + `heaptrack_gui` | Every allocation: where, how many, how big; prove zero on the hot path | W8–9 |
| | `valgrind --tool=massif` + massif-visualizer | Heap size over time | W9 |
| **Memory errors** | ASan + LSan (`asan` preset) | Out-of-bounds, use-after-free, leaks | W1 |
| | UBSan | Undefined behaviour: overflow, misaligned access, bad shifts | W1 |
| | `valgrind --tool=memcheck` | Second opinion when ASan can't be used | W4 |
| **Concurrency** | TSan (`tsan` preset) | Data races | W11 |
| **Static analysis** | `clang-tidy` | Bugs, performance and modernisation checks | W1 |
| | `cppcheck` | A second static analyser; catches different things | W2 |
| | Compiler warnings + `-Werror` | The cheapest static analysis | W1 |
| | `clang-format` | Consistent formatting, checked in CI | W1 |
| | `clangd` | Editor: errors, go-to-definition, clang-tidy inline | W1 |
| **Testing** | GoogleTest | Unit, invariant and differential tests | W1 |
| | libFuzzer (`-fsanitize=fuzzer,address`) | Fuzz the ITCH parser; later, random order sequences against the risk gateway's invariants | W4, W17 |
| | Coverage: `gcovr` (GCC) or `llvm-cov` | Which lines your tests miss; aim high on `feed/`, `book/`, `risk/` | W2 |

### CI/CD (GitHub Actions), built up over time

| Week | Add to CI |
|---|---|
| W1 | Build + tests on GCC and Clang; ASan/UBSan and TSan jobs; `-Werror`; clang-format check; clang-tidy; ccache cache |
| W2 | cppcheck; coverage report (gcovr) uploaded as an artifact, coverage badge in the README |
| W4 | Short fuzzing run (e.g. 60 s) on every push to `main` |
| W5 | Benchmark smoke run on every PR; nightly full benchmark with results stored and plotted (e.g. `github-action-benchmark`) so regressions are visible. CI machines are noisy: compare trends, and only trust absolute numbers from your own machine |
| W13 | Branch protection on `main`: PRs only, CI must pass; Dependabot for GitHub Actions versions |
| W22 | Release workflow: tag `v1.0` builds release binaries and publishes a Docker image to GitHub Container Registry |
| W26 | (Phase 6b) Go and web jobs: `gofmt`, `go vet`, `go test -race`, `tsc`, web build |

Work through PRs on your own repo from week 13, even alone: it gives you a reviewable history and
CI on every change, which is how teams actually work.

## Cheat sheet

```bash
perf stat -e cycles,instructions,cache-misses,branch-misses ./bench
perf record -g ./bench && perf report
perf annotate
perf record --call-graph dwarf ./app && perf script \
  | ~/tools/FlameGraph/stackcollapse-perf.pl | ~/tools/FlameGraph/flamegraph.pl > flame.svg
perf c2c record ./app && perf c2c report
taskset -c 2 ./app
heaptrack ./app
valgrind --tool=cachegrind ./app
hyperfine './feed_parser data/sample.itch'
hotspot perf.data                                   # GUI for a perf recording
heaptrack_gui heaptrack.app.*.zst
valgrind --tool=callgrind ./app && kcachegrind callgrind.out.*
valgrind --tool=massif ./app && massif-visualizer massif.out.*
clang-tidy -p build/debug src/*.cpp                 # uses compile_commands.json
run-clang-tidy -p build/debug                       # whole project, in parallel
cppcheck --project=build/debug/compile_commands.json --enable=all
clang-format -i $(git ls-files '*.cpp' '*.hpp')
gcovr -r . --html-details -o coverage.html          # after running tests in a --coverage build
./fuzz_itch -max_total_time=60 corpus/
```
