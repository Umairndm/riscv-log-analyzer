#!/bin/bash
#
# setup_env.sh — Verify that all tools required by riscv-log-analyzer
# are installed, and print their versions.
#
# Usage: ./setup_env.sh

set -euo pipefail

REQUIRED_TOOLS=(bash grep sed awk sort wc git make)
MISSING=0

# Check a single tool: print [OK]/version or [MISSING].
check_tool() {
    local tool="$1"
    if command -v "$tool" >/dev/null 2>&1; then
        local version
        version=$("$tool" --version 2>&1 | head -n 1 || true)
        printf "  [OK]      %-6s %s\n" "$tool" "$version"
    else
        printf "  [MISSING] %s\n" "$tool"
        MISSING=1
    fi
}

# Run the check across every required tool.
run_checks() {
    for tool in "${REQUIRED_TOOLS[@]}"; do
        check_tool "$tool"
    done
}

echo "=== riscv-log-analyzer environment check ==="
run_checks
echo

if [ "$MISSING" -eq 0 ]; then
    echo "All required tools are installed. You're ready to go."
    exit 0
else
    echo "One or more required tools are missing. Please install them before continuing." >&2
    exit 1
fi
