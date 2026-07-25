SCRIPTS_DIR := scripts
SETUP       := $(SCRIPTS_DIR)/setup_env.sh

.PHONY: help setup

help:
	@echo "riscv-log-analyzer -- run 'make help' after more targets are added"

setup:
	@chmod +x $(SETUP)
	@$(SETUP)
