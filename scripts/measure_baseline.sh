#!/bin/bash
# Performance Baseline for ADR-051 Phase 1
# Measures compilation time and binary size before/after refactoring

set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CRATE="wifi-densepose-sensing-server"
BINARY="wifi-densepose-sensing-server"

echo "=========================================="
echo "RuView Sensing Server - Performance Baseline"
echo "=========================================="
echo

# Clean build
echo "1. Cleaning previous build..."
cd "$PROJECT_ROOT/rust-port/wifi-densepose-rs"
cargo clean
echo

# Cold compile time
echo "2. Measuring cold compilation time (release)..."
START=$(date +%s.%N)
cargo build --release --package $CRATE 2>&1 | tail -5
END=$(date +%s.%N)
COLD_TIME=$(echo "$END - $START" | bc)
echo "   Cold compile time: ${COLD_TIME}s"
echo

# Incremental compile time (touch main.rs)
echo "3. Measuring incremental compilation time (main.rs change)..."
touch crates/$CRATE/src/main.rs
START=$(date +%s.%N)
cargo build --release --package $CRATE 2>&1 | tail -5
END=$(date +%s.%N)
INCR_TIME=$(echo "$END - $START" | bc)
echo "   Incremental compile time: ${INCR_TIME}s"
echo

# Incremental compile time (touch cli.rs)
echo "4. Measuring incremental compilation time (cli.rs change)..."
touch crates/$CRATE/src/cli.rs
START=$(date +%s.%N)
cargo build --release --package $CRATE 2>&1 | tail -5
END=$(date +%s.%N)
INCR_CLI_TIME=$(echo "$END - $START" | bc)
echo "   Incremental compile time (cli.rs): ${INCR_CLI_TIME}s"
echo

# Binary size
echo "5. Measuring binary size..."
BINARY_PATH="target/release/$BINARY"
if [ -f "$BINARY_PATH" ]; then
    BINARY_SIZE=$(ls -lh "$BINARY_PATH" | awk '{print $5}')
    BINARY_BYTES=$(stat -c%s "$BINARY_PATH")
    echo "   Binary size: $BINARY_SIZE ($BINARY_BYTES bytes)"
else
    echo "   ERROR: Binary not found at $BINARY_PATH"
    exit 1
fi
echo

# Line counts
echo "6. Counting lines of code..."
MAIN_LINES=$(wc -l < crates/$CRATE/src/main.rs)
CLI_LINES=$(wc -l < crates/$CRATE/src/cli.rs 2>/dev/null || echo "0")
STATE_LINES=$(wc -l < crates/$CRATE/src/state.rs 2>/dev/null || echo "0")
TOTAL_LINES=$((MAIN_LINES + CLI_LINES + STATE_LINES))
echo "   main.rs: $MAIN_LINES lines"
echo "   cli.rs: $CLI_LINES lines"
echo "   state.rs: $STATE_LINES lines"
echo "   Total: $TOTAL_LINES lines"
echo

# Test count
echo "7. Counting tests..."
TEST_COUNT=$(grep -r "#\[test\]" crates/$CRATE/src/ | wc -l || echo "0")
echo "   Unit tests: $TEST_COUNT"
echo

# Summary
echo "=========================================="
echo "BASELINE SUMMARY"
echo "=========================================="
echo "Cold compile time:     ${COLD_TIME}s"
echo "Incremental (main.rs): ${INCR_TIME}s"
echo "Incremental (cli.rs):  ${INCR_CLI_TIME}s"
echo "Binary size:           $BINARY_SIZE"
echo "main.rs lines:         $MAIN_LINES"
echo "Total source lines:    $TOTAL_LINES"
echo "Unit test count:       $TEST_COUNT"
echo "=========================================="
echo
echo "Target metrics (after Phase 5):"
echo "  - Incremental compile: < 3.0s"
echo "  - main.rs lines: < 500"
echo "  - Binary size: no increase"
echo "  - Test count: > 50"
echo

# Save to file for comparison
BASELINE_FILE="$PROJECT_ROOT/docs/adr/performance-baseline-phase1.txt"
cat > "$BASELINE_FILE" <<EOF
# Performance Baseline - Phase 1
Date: $(date -Iseconds)
Git commit: $(git rev-parse --short HEAD)

Cold compile time:     ${COLD_TIME}s
Incremental (main.rs): ${INCR_TIME}s
Incremental (cli.rs):  ${INCR_CLI_TIME}s
Binary size:           $BINARY_SIZE ($BINARY_BYTES bytes)
main.rs lines:         $MAIN_LINES
cli.rs lines:          $CLI_LINES
state.rs lines:        $STATE_LINES
Total source lines:    $TOTAL_LINES
Unit test count:       $TEST_COUNT
EOF

echo "Baseline saved to: $BASELINE_FILE"
