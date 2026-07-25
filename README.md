# riscv-log-analyzer

A shell-based tool for parsing RISC-V simulation log files, extracting
pass/fail/skip statistics and execution-time metrics, and generating
text, CSV, and HTML reports.

Built for **MEDS Module 1 — Grand Assignment** (Development Environment,
Shell & Git), Summer Training Programme 2026, Cohort 4, Department of
Electrical Engineering, UET Lahore.

> Student: Umair (2023-EE-115, Section B)

## Table of Contents

- [Description](#description)
- [Repository Structure](#repository-structure)
- [Installation](#installation)
- [Usage](#usage)
- [Sample Output](#sample-output)
- [Log Format](#log-format)
- [Makefile Targets](#makefile-targets)
- [Bonus Features](#bonus-features)
- [Testing](#testing)

## Description

RISC-V test suites (e.g. `riscv-arch-test`) produce simulation logs with
hundreds of `TEST PASS` / `TEST FAIL` / `TEST SKIP` lines. Scrolling through
these by hand is slow and error-prone. `riscv-log-analyzer` automates that:
point it at a log file and it gives you a clean summary — pass rate, which
tests failed, and timing statistics — in whichever format you need.

This project ties together everything from Module 1: Bash scripting
(argument parsing, functions, `set -euo pipefail`, error handling), Git
workflow (branches, merges, conflict resolution), and Make (targets,
variables, pattern-driven automation).

## Repository Structure

```
riscv-log-analyzer/
├── README.md               # This file
├── Makefile                # Build & run automation
├── .gitignore               # Ignore rules (generated output, OS/editor files)
├── scripts/
│   ├── analyze.sh           # Main analysis script
│   ├── setup_env.sh         # Environment/tool-check script
│   └── generate_report.sh   # HTML report generator
├── test_data/
│   ├── sample_sim.log        # General mixed-result sample log
│   ├── sample_pass.log       # Log where every test passes
│   └── sample_fail.log       # Log with some failures and a skip
├── output/                  # Generated reports (gitignored)
└── docs/
    └── USAGE.md              # Detailed command reference
```

## Installation

```bash
git clone git@github.com:<your-username>/riscv-log-analyzer.git
cd riscv-log-analyzer
make setup      # Verify bash, grep, sed, awk, sort, wc, git, make are installed
```

No compilation is required — everything is plain Bash plus standard
POSIX/GNU utilities.

## Usage

```bash
scripts/analyze.sh <logfile> [--format text|csv] [--output <path>] \
                    [--compare <logfile2>] [--verbose] [--help]
```

**Basic analysis:**

```bash
scripts/analyze.sh test_data/sample_fail.log
```

**CSV output, written to a file:**

```bash
scripts/analyze.sh test_data/sample_pass.log --format csv --output output/pass.csv
```

**Compare two runs for regressions (bonus feature):**

```bash
scripts/analyze.sh test_data/sample_pass.log --compare test_data/sample_fail.log
```

See [docs/USAGE.md](docs/USAGE.md) for the full command reference,
including `setup_env.sh`, `generate_report.sh`, and every Makefile target.

## Sample Output

```
$ scripts/analyze.sh test_data/sample_fail.log
=== RISC-V Simulation Log Analysis ===
Log file: test_data/sample_fail.log
Analysis date: 2026-07-25 06:26:10

--- Results Summary ---
Total tests: 25
Passed:      22 (88.0%)
Failed:      2 (8.0%)
Skipped:     1 (4.0%)

--- Failed Tests ---
  1. rv32i-sll
  2. rv32i-beq

--- Timing Statistics ---
Min time: 0.42s (rv32i-nop)
Max time: 2.31s (rv32i-mul)
Avg time: 0.78s

--- Verdict: FAIL ---
```

(The `Verdict` line is printed in green for PASS and red for FAIL in a
real terminal.)

## Log Format

```
[2026-05-01 10:23:45] TEST START: rv32i-add
[2026-05-01 10:23:46] TEST PASS: rv32i-add (0.82s)
[2026-05-01 10:23:47] TEST FAIL: rv32i-sll (1.02s)
[2026-05-01 10:23:48] ERROR: Signature mismatch at line 42
[2026-05-01 10:23:48] TEST SKIP: rv32i-srl (not supported)
[2026-05-01 10:30:12] SUMMARY: 25 tests, 22 passed, 2 failed, 1 skipped
```

Full details in [docs/USAGE.md](docs/USAGE.md#log-file-format).

## Makefile Targets

| Command       | What it does                                             |
|---------------|-----------------------------------------------------------|
| `make all`    | Analyze every log in `test_data/`                         |
| `make test`   | Regression-check exit codes against known-good/bad logs   |
| `make report` | Generate CSV + HTML reports into `output/`                |
| `make clean`  | Remove everything in `output/`                             |
| `make setup`  | Verify required tools are installed                        |
| `make help`   | List all targets with descriptions                         |

## Bonus Features

- `--compare <logfile2>` — diff two logs and flag regressions (tests that
  passed in the baseline but now fail or are skipped)
- Colored terminal output (green PASS / red FAIL) via ANSI escape codes
- `generate_report.sh` — a self-contained HTML report across all sample logs
- Careful, explicit long-option argument parsing (`--format`, `--output`,
  `--compare`, `--verbose`, `--help`) with dedicated error handling for
  missing/invalid values

## Testing

```bash
make test
```

This runs `analyze.sh` against `sample_pass.log` (expects exit code `0`)
and `sample_fail.log` (expects exit code `1`), confirming the script's
pass/fail detection and exit-code contract both hold.

---

*"Your terminal is your workshop. Master it."* — MEDS, UET Lahore
