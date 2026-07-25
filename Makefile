# Makefile for riscv-log-analyzer
# Automates running, testing, and reporting for the log analyzer scripts.

SHELL       := /bin/bash
SCRIPTS_DIR := scripts
TEST_DIR    := test_data
OUTPUT_DIR  := output

ANALYZE     := $(SCRIPTS_DIR)/analyze.sh
SETUP       := $(SCRIPTS_DIR)/setup_env.sh
REPORT      := $(SCRIPTS_DIR)/generate_report.sh

LOGS        := $(wildcard $(TEST_DIR)/*.log)

.PHONY: all test report clean help setup

## all: Run the analyzer on every log file in test_data/
all: $(OUTPUT_DIR)
	@chmod +x $(SCRIPTS_DIR)/*.sh
	@for log in $(LOGS); do \
		echo "=== Analyzing $$log ==="; \
		$(ANALYZE) "$$log" || true; \
		echo; \
	done

$(OUTPUT_DIR):
	@mkdir -p $(OUTPUT_DIR)

## test: Run the analyzer against each sample log and confirm expected exit codes
test: $(OUTPUT_DIR)
	@chmod +x $(SCRIPTS_DIR)/*.sh
	@echo "Running regression tests..."
	@$(ANALYZE) $(TEST_DIR)/sample_pass.log > /dev/null && \
		echo "  [PASS] sample_pass.log correctly reports success (exit 0)" || \
		(echo "  [FAIL] sample_pass.log should exit 0" && exit 1)
	@if $(ANALYZE) $(TEST_DIR)/sample_fail.log > /dev/null; then \
		echo "  [FAIL] sample_fail.log should exit 1"; exit 1; \
	else \
		echo "  [PASS] sample_fail.log correctly reports failure (exit 1)"; \
	fi
	@echo "All regression tests completed successfully."

## report: Generate CSV + HTML reports for every log file into output/
report: $(OUTPUT_DIR)
	@chmod +x $(SCRIPTS_DIR)/*.sh
	@for log in $(LOGS); do \
		name=$$(basename "$$log" .log); \
		$(ANALYZE) "$$log" --format csv --output $(OUTPUT_DIR)/$$name.csv || true; \
	done
	@$(REPORT) $(OUTPUT_DIR)
	@echo "Reports written to $(OUTPUT_DIR)/"

## clean: Remove all generated output files
clean:
	rm -rf $(OUTPUT_DIR)

## setup: Check that all required tools are installed
setup:
	@chmod +x $(SETUP)
	@$(SETUP)

## help: Show this help message with all available targets
help:
	@echo "Available targets:"
	@grep -E '^## ' $(MAKEFILE_LIST) | sed -E 's/^## /  /'
