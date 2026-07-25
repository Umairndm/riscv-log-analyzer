#!/bin/bash
#
# generate_report.sh — Generate a single HTML summary report covering every
# log file in test_data/, by shelling out to analyze.sh for each one.
#
# Usage: ./generate_report.sh [output_dir]   (default output_dir: output)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ANALYZE="$SCRIPT_DIR/analyze.sh"

OUTPUT_DIR="${1:-$PROJECT_ROOT/output}"
OUTPUT_FILE="$OUTPUT_DIR/report.html"
TEST_DIR="$PROJECT_ROOT/test_data"

mkdir -p "$OUTPUT_DIR"

# Build a single <tr> for one log file by pulling stats from analyze.sh's
# CSV output.
html_row() {
    local file="$1"
    local csv
    csv=$("$ANALYZE" "$file" --format csv || true)

    local total pass fail skip
    total=$(echo "$csv" | awk -F, '$1=="total_tests"{print $2}')
    pass=$(echo "$csv"  | awk -F, '$1=="passed"{print $2}')
    fail=$(echo "$csv"  | awk -F, '$1=="failed"{print $2}')
    skip=$(echo "$csv"  | awk -F, '$1=="skipped"{print $2}')

    local status_class="pass"
    [ "$fail" -gt 0 ] && status_class="fail"

    cat <<ROW
    <tr class="$status_class">
      <td>$(basename "$file")</td>
      <td>$total</td>
      <td>$pass</td>
      <td>$fail</td>
      <td>$skip</td>
    </tr>
ROW
}

{
cat <<HTML_HEAD
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>RISC-V Log Analyzer Report</title>
<style>
  body { font-family: Arial, Helvetica, sans-serif; margin: 2rem; background:#f7f7f7; color:#1a1a2e; }
  h1 { color: #14213d; }
  table { border-collapse: collapse; width: 100%; background: white; box-shadow: 0 1px 3px rgba(0,0,0,0.1); }
  th, td { border: 1px solid #ddd; padding: 8px 14px; text-align: left; }
  th { background: #14213d; color: white; }
  tr.fail { background: #fdecea; }
  tr.pass { background: #eafaf1; }
  .timestamp { color: #666; font-size: 0.9rem; }
</style>
</head>
<body>
<h1>RISC-V Simulation Log Report</h1>
<p class="timestamp">Generated: $(date '+%Y-%m-%d %H:%M:%S')</p>
<table>
  <tr><th>Log File</th><th>Total</th><th>Passed</th><th>Failed</th><th>Skipped</th></tr>
HTML_HEAD

for f in "$TEST_DIR"/*.log; do
    [ -f "$f" ] && html_row "$f"
done

cat <<HTML_TAIL
</table>
</body>
</html>
HTML_TAIL
} > "$OUTPUT_FILE"

echo "HTML report generated: $OUTPUT_FILE"
