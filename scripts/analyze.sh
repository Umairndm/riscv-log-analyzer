#!/bin/bash
#
# analyze.sh — RISC-V simulation log analyzer
#
# Parses RISC-V test-suite simulation logs and reports pass/fail/skip
# statistics, failing test names, and execution-time statistics.
#
# Usage:
#   ./analyze.sh <logfile> [--format text|csv] [--output <path>]
#                [--compare <logfile2>] [--verbose] [--help]
#
# Part of the MEDS Module 1 Grand Assignment (riscv-log-analyzer).

set -euo pipefail

# ----------------------------- Globals --------------------------------
SCRIPT_NAME="$(basename "$0")"
FORMAT="text"
OUTPUT_PATH=""
VERBOSE=0
LOGFILE=""
COMPARE_FILE=""

# ANSI colors (bonus: colored output)
readonly COLOR_RED='\033[0;31m'
readonly COLOR_GREEN='\033[0;32m'
readonly COLOR_RESET='\033[0m'

# ------------------------------ Functions ------------------------------

# Print usage/help text.
print_usage() {
    cat <<EOF
Usage: ${SCRIPT_NAME} <logfile> [OPTIONS]

Analyze a RISC-V simulation log file and print a summary report.

Arguments:
  <logfile>              Path to the simulation log file (required)

Options:
  --format [text|csv]    Output format (default: text)
  --output <path>        Write the report to a file instead of stdout
  --compare <logfile2>   Compare against another log and report regressions
  --verbose              Print extra diagnostic information to stderr
  --help                 Show this help message and exit

Examples:
  ${SCRIPT_NAME} test_data/sample_fail.log
  ${SCRIPT_NAME} test_data/sample_fail.log --format csv --output output/report.csv
  ${SCRIPT_NAME} test_data/sample_pass.log --compare test_data/sample_fail.log
EOF
}

# Print an error message to stderr and exit non-zero.
error_exit() {
    echo "Error: $1" >&2
    echo "Try '${SCRIPT_NAME} --help' for usage information." >&2
    exit 1
}

# Print a message only when --verbose was passed.
log_verbose() {
    [ "$VERBOSE" -eq 1 ] && echo "[VERBOSE] $1" >&2
    return 0
}

# Parse a log file and populate: TOTAL_TESTS, PASS_COUNT, FAIL_COUNT,
# SKIP_COUNT, FAIL_NAMES[] and TIMES[].
parse_log() {
    local file="$1"

    [ -f "$file" ] || error_exit "Log file not found: $file"
    [ -r "$file" ] || error_exit "Log file is not readable: $file"

    log_verbose "Parsing log file: $file"

    PASS_COUNT=$(grep -c "TEST PASS:" "$file" 2>/dev/null || true)
    FAIL_COUNT=$(grep -c "TEST FAIL:" "$file" 2>/dev/null || true)
    SKIP_COUNT=$(grep -c "TEST SKIP:" "$file" 2>/dev/null || true)
    PASS_COUNT=${PASS_COUNT:-0}
    FAIL_COUNT=${FAIL_COUNT:-0}
    SKIP_COUNT=${SKIP_COUNT:-0}
    TOTAL_TESTS=$((PASS_COUNT + FAIL_COUNT + SKIP_COUNT))

    if [ "$TOTAL_TESTS" -eq 0 ]; then
        error_exit "No recognizable test results found in $file"
    fi

    mapfile -t FAIL_NAMES < <(grep "TEST FAIL:" "$file" | \
        sed -E 's/.*TEST FAIL:[[:space:]]*([^ ]+).*/\1/')

    mapfile -t TIMES < <(grep -E "TEST (PASS|FAIL):" "$file" | \
        grep -oE '\([0-9]+\.[0-9]+s\)' | tr -d '()s')

    log_verbose "Found: ${PASS_COUNT} pass, ${FAIL_COUNT} fail, ${SKIP_COUNT} skip"
}

# Compute MIN_TIME, MAX_TIME, AVG_TIME, MIN_TEST, MAX_TEST from TIMES[].
compute_stats() {
    if [ "${#TIMES[@]}" -eq 0 ]; then
        MIN_TIME="N/A"; MAX_TIME="N/A"; AVG_TIME="N/A"
        MIN_TEST="N/A"; MAX_TEST="N/A"
        return
    fi

    local names_times
    mapfile -t names_times < <(grep -E "TEST (PASS|FAIL):" "$LOGFILE" | \
        sed -E 's/.*TEST (PASS|FAIL):[[:space:]]*([^ ]+)[[:space:]]*\(([0-9.]+)s\).*/\2 \3/')

    read -r MIN_TEST MIN_TIME <<< "$(printf '%s\n' "${names_times[@]}" | sort -k2 -n | head -1)"
    read -r MAX_TEST MAX_TIME <<< "$(printf '%s\n' "${names_times[@]}" | sort -k2 -n | tail -1)"
    AVG_TIME=$(printf '%s\n' "${TIMES[@]}" | \
        awk '{sum+=$1; n++} END {if (n>0) printf "%.2f", sum/n; else print "0.00"}')
}

# Print a colorized PASS/FAIL verdict line.
print_verdict() {
    if [ "$FAIL_COUNT" -eq 0 ]; then
        echo -e "${COLOR_GREEN}--- Verdict: PASS ---${COLOR_RESET}"
    else
        echo -e "${COLOR_RED}--- Verdict: FAIL ---${COLOR_RESET}"
    fi
}

# Render the human-readable text report.
render_text_report() {
    local pass_pct fail_pct skip_pct
    pass_pct=$(awk -v p="$PASS_COUNT" -v t="$TOTAL_TESTS" 'BEGIN{printf "%.1f", (p/t)*100}')
    fail_pct=$(awk -v f="$FAIL_COUNT" -v t="$TOTAL_TESTS" 'BEGIN{printf "%.1f", (f/t)*100}')
    skip_pct=$(awk -v s="$SKIP_COUNT" -v t="$TOTAL_TESTS" 'BEGIN{printf "%.1f", (s/t)*100}')

    echo "=== RISC-V Simulation Log Analysis ==="
    echo "Log file: $LOGFILE"
    echo "Analysis date: $(date '+%Y-%m-%d %H:%M:%S')"
    echo
    echo "--- Results Summary ---"
    echo "Total tests: $TOTAL_TESTS"
    printf "Passed:      %d (%s%%)\n" "$PASS_COUNT" "$pass_pct"
    printf "Failed:      %d (%s%%)\n" "$FAIL_COUNT" "$fail_pct"
    printf "Skipped:     %d (%s%%)\n" "$SKIP_COUNT" "$skip_pct"
    echo

    if [ "$FAIL_COUNT" -gt 0 ]; then
        echo "--- Failed Tests ---"
        local i=1
        for name in "${FAIL_NAMES[@]}"; do
            echo "  $i. $name"
            i=$((i + 1))
        done
        echo
    fi

    echo "--- Timing Statistics ---"
    echo "Min time: ${MIN_TIME}s ($MIN_TEST)"
    echo "Max time: ${MAX_TIME}s ($MAX_TEST)"
    echo "Avg time: ${AVG_TIME}s"
    echo
    print_verdict
}

# Render the report as CSV (key,value pairs — easy to pipe into other tools).
render_csv_report() {
    echo "metric,value"
    echo "log_file,$LOGFILE"
    echo "total_tests,$TOTAL_TESTS"
    echo "passed,$PASS_COUNT"
    echo "failed,$FAIL_COUNT"
    echo "skipped,$SKIP_COUNT"
    echo "min_time_s,$MIN_TIME"
    echo "max_time_s,$MAX_TIME"
    echo "avg_time_s,$AVG_TIME"
    local i=1
    for name in "${FAIL_NAMES[@]}"; do
        echo "failed_test_$i,$name"
        i=$((i + 1))
    done
}

# Bonus: --compare mode. Reports tests that PASSed in the baseline log
# but FAIL or SKIP in the current log (i.e. regressions).
compare_logs() {
    local baseline="$1"
    local current="$2"

    [ -f "$baseline" ] || error_exit "Baseline log not found: $baseline"
    [ -f "$current" ] || error_exit "Comparison log not found: $current"

    mapfile -t baseline_pass < <(grep "TEST PASS:" "$baseline" | \
        sed -E 's/.*TEST PASS:[[:space:]]*([^ ]+).*/\1/')
    mapfile -t current_bad < <(grep -E "TEST (FAIL|SKIP):" "$current" | \
        sed -E 's/.*TEST (FAIL|SKIP):[[:space:]]*([^ ]+).*/\2/')

    echo "=== Regression Comparison ==="
    echo "Baseline: $baseline"
    echo "Current:  $current"
    echo

    local found=0
    for name in "${baseline_pass[@]}"; do
        for bad in "${current_bad[@]}"; do
            if [ "$name" = "$bad" ]; then
                echo -e "  ${COLOR_RED}REGRESSION:${COLOR_RESET} $name (passed in baseline, now failing/skipped)"
                found=1
            fi
        done
    done

    if [ "$found" -eq 0 ]; then
        echo -e "${COLOR_GREEN}No regressions found.${COLOR_RESET}"
    fi
}

# ------------------------------ Argument Parsing ------------------------------

if [ $# -eq 0 ]; then
    print_usage
    exit 1
fi

case "$1" in
    --help)
        print_usage
        exit 0
        ;;
    --*)
        error_exit "The log file must be given as the first argument"
        ;;
    *)
        LOGFILE="$1"
        shift
        ;;
esac

while [ $# -gt 0 ]; do
    case "$1" in
        --format)
            [ $# -ge 2 ] || error_exit "--format requires an argument (text|csv)"
            FORMAT="$2"
            shift 2
            ;;
        --output)
            [ $# -ge 2 ] || error_exit "--output requires a path argument"
            OUTPUT_PATH="$2"
            shift 2
            ;;
        --compare)
            [ $# -ge 2 ] || error_exit "--compare requires a log file argument"
            COMPARE_FILE="$2"
            shift 2
            ;;
        --verbose)
            VERBOSE=1
            shift
            ;;
        --help)
            print_usage
            exit 0
            ;;
        *)
            error_exit "Unknown option: $1"
            ;;
    esac
done

case "$FORMAT" in
    text|csv) ;;
    *) error_exit "Invalid --format value: '$FORMAT' (expected 'text' or 'csv')" ;;
esac

# ------------------------------ Main ------------------------------

parse_log "$LOGFILE"
compute_stats

if [ -n "$COMPARE_FILE" ]; then
    REPORT=$(compare_logs "$LOGFILE" "$COMPARE_FILE")
elif [ "$FORMAT" = "csv" ]; then
    REPORT=$(render_csv_report)
else
    REPORT=$(render_text_report)
fi

if [ -n "$OUTPUT_PATH" ]; then
    mkdir -p "$(dirname "$OUTPUT_PATH")"
    echo "$REPORT" > "$OUTPUT_PATH"
    log_verbose "Report written to $OUTPUT_PATH"
else
    echo "$REPORT"
fi

if [ "$FAIL_COUNT" -eq 0 ]; then
    exit 0
else
    exit 1
fi
