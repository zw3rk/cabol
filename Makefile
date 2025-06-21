.PHONY: help build test clean repl doc fmt lint setup

# Default target
help: ## Show this help message
	@echo "CABOL Compiler - Available targets:"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'
	@echo ""
	@echo "Usage: make <target>"

setup: ## Initialize project dependencies and environment
	@echo "Setting up CABOL development environment..."
	@dune init project cabol || true
	@echo "Environment setup complete. Run 'direnv allow' to load the Nix environment."

build: ## Build the CABOL compiler
	@echo "Building CABOL compiler..."
	@dune build

test: ## Run all tests
	@echo "Running tests..."
	@dune test

test-unit: ## Run unit tests only
	@echo "Running unit tests..."
	@dune test test/unit

test-integration: ## Run integration tests only
	@echo "Running integration tests..."
	@dune test test/integration

test-contracts: ## Test compilation of all sample contracts
	@echo "Testing compilation of sample contracts..."
	@for f in test/contracts/*.cabol; do \
		echo "Compiling $$f..."; \
		dune exec cabol -- compile "$$f" > /dev/null && echo "  ✓ Success" || echo "  ✗ Failed"; \
	done

install: ## Install the cabol compiler
	@echo "Installing cabol compiler..."
	@dune install

clean: ## Clean build artifacts
	@echo "Cleaning build artifacts..."
	@dune clean
	@rm -rf _build

repl: ## Start OCaml REPL with project modules
	@echo "Starting OCaml REPL..."
	@dune utop

doc: ## Generate documentation
	@echo "Generating documentation..."
	@dune build @doc

fmt: ## Format OCaml code
	@echo "Formatting code..."
	@dune fmt

lint: ## Run static analysis
	@echo "Running linters..."
	@dune build @check

watch: ## Watch files and rebuild on changes
	@echo "Watching for changes..."
	@dune build --watch

install: build ## Install the CABOL compiler
	@echo "Installing CABOL compiler..."
	@dune install

# Development targets
dev: ## Start development mode with auto-rebuild
	@make watch

parser-test: ## Test parser with sample CABOL files
	@echo "Testing parser..."
	@find test/contracts -name "*.cabol" -exec echo "Parsing {}" \; -exec dune exec cabol -- parse {} \; 2>/dev/null || echo "Parser not yet implemented"

cps-test: ## Test CPS transformation
	@echo "Testing CPS transformation..."
	@dune exec cabol -- cps-test 2>/dev/null || echo "CPS transformer not yet implemented"

uplc-test: ## Test UPLC code generation
	@echo "Testing UPLC generation..."
	@dune exec cabol -- uplc-test 2>/dev/null || echo "UPLC compiler not yet implemented"

# Task management
tasks: ## Show current tasks using GTD
	@gtd list || echo "GTD not available. Run 'direnv allow' to load environment."

task-add: ## Add a new task (usage: make task-add TASK="description")
	@gtd add "$(TASK)" || echo "GTD not available. Run 'direnv allow' to load environment."

task-done: ## Mark task as done (usage: make task-done ID=1)
	@gtd done $(ID) || echo "GTD not available. Run 'direnv allow' to load environment."