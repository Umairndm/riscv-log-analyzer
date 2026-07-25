# Usage Guide

Detailed command reference for `riscv-log-analyzer`. For a quick overview,
see the main [README](../README.md).

## Table of Contents

- [analyze.sh](#analyzesh)
- [setup_env.sh](#setup_envsh)
- [generate_report.sh](#generate_reportsh)
- [Makefile targets](#makefile-targets)
- [Log file format](#log-file-format)
- [Exit codes](#exit-codes)

## analyze.sh

```
scripts/analyze.sh <logfile> [OPTIONS]
```

### Arguments

| Argument   | Required | Description                          |
|------------|----------|---------------------------------------|
| `<logfile>`| Yes      | Path to a RISC-V simulation log file  |

### Options

| Option                | Description                                                   |
|------------------------|----------------------------------------------------------------|
| `--format [text\|csv]` | Output format. Defaults to `text`.                             |
| `--output <path>`      | Write the report to `<path>` instead of printing to stdout.    |
| `--compare <logfile2>` | Compare `<logfile>` (baseline) against `<logfile2>` (current) and report regressions. |
| `--verbose`            | Print diagnostic messages to stderr while parsing.             |
| `--help`               | Print usage information and exit.                              |

### Examples

Analyze a log and print a text report:

```bash
scripts/analyze.sh test_data/sample_fail.log
```

Write a CSV report to a file:

```bash
scripts/analyze.sh test_data/sample_fail.log --format csv --output output/fail_report.csv
```

Check for verbose diagnostics while parsing:

```bash
scripts/analyze.sh test_data/sample_pass.log --verbose
```

Compare a baseline log against a newer run to spot regressions:

```bash
scripts/analyze.sh test_data/sample_pass.log --compare test_data/sample_fail.log
```

## setup_env.sh

```
scripts/setup_env.sh
```

Checks that `bash`, `grep`, `sed`, `awk`, `sort`, `wc`, `git`, and `make` are
all installed and prints their versions. Exits `0` if everything is present,
`1` if anything is missing.

## generate_report.sh

```
scripts/generate_report.sh [output_dir]
```

Runs `analyze.sh` against every `*.log` file under `test_data/` and produces
a single HTML report (`report.html`) summarizing all of them in a table,
color-coded green (pass) / red (fail). `output_dir` defaults to `output/`.

## Makefile targets

| Target   | Description                                                       |
|----------|--------------------------------------------------------------------|
| `all`    | Run the analyzer on every log file in `test_data/`.                |
| `test`   | Run regression checks: confirms `sample_pass.log` exits 0 and `sample_fail.log` exits 1. |
| `report` | Generate a CSV report per log file plus one combined HTML report, all written to `output/`. |
| `clean`  | Remove everything under `output/`.                                  |
| `setup`  | Run `setup_env.sh` to verify required tools are installed.         |
| `help`   | List all available targets with descriptions.                      |

## Log file format

`analyze.sh` expects one test event per line, timestamped like this:

```
[YYYY-MM-DD HH:MM:SS] TEST START: <test-name>
[YYYY-MM-DD HH:MM:SS] TEST PASS: <test-name> (<seconds>s)
[YYYY-MM-DD HH:MM:SS] TEST FAIL: <test-name> (<seconds>s)
[YYYY-MM-DD HH:MM:SS] ERROR: <free-form error text>
[YYYY-MM-DD HH:MM:SS] TEST SKIP: <test-name> (<reason>)
[YYYY-MM-DD HH:MM:SS] SUMMARY: <n> tests, <p> passed, <f> failed, <s> skipped
```

Only the `TEST PASS`, `TEST FAIL`, and `TEST SKIP` lines are parsed for
statistics; `TEST START`, `ERROR`, and `SUMMARY` lines are informational and
ignored by the analyzer (the analyzer computes its own summary rather than
trusting the log's).

## Exit codes

| Code | Meaning                                  |
|------|--------------------------------------------|
| `0`  | Log parsed successfully and no tests failed |
| `1`  | Log parsed successfully but ≥1 test failed, OR an error occurred (bad arguments, missing file, unreadable file, unrecognized format) |
