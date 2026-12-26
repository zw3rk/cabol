.PHONY: help build test clean repl doc fmt lint setup test-r4p1l-params-golden update-r4p1l-params-golden test-kernel test-ox-d04-live-chain test-ox-d04-installed-api test-ox-d04-extractor-package test-pluc-parse test-pluc-eval test-pluc-costs test-pluc-integration test-o3-correctness test-cip171 test-blaster test-blaster-strict test-blaster-nix test-blaster-generator-identity test-blaster-smoke-strict test-blaster-smoke-strict-nix test-blaster-smoke-datum-spine test-blaster-smoke-datum-spine-nix test-blaster-ctf-strict test-blaster-ctf-nix test-blaster-ctf-prep-cek-nix test-blaster-ctf-prep-cek-legacy-list-nix test-blaster-ctf-01-nix test-blaster-ctf-02-nix test-blaster-ctf-03-nix test-blaster-ctf-04-nix test-blaster-ctf-05-nix test-blaster-ctf-06-nix test-blaster-ctf-07-nix test-blaster-ctf-08-nix test-blaster-ctf-09-nix test-blaster-ctf-10-nix test-blaster-bank-00-nix test-blaster-bank-01-nix test-blaster-bank-02-nix test-blaster-bank-03-nix test-blaster-bank-04-nix test-blaster-bank-05-nix test-blaster-bank-06-nix test-blaster-bank-07-nix test-blaster-bank-08-nix test-blaster-bank-09-nix test-blaster-bank-10-nix test-blaster-bank-11-nix test-blaster-bank-12-nix test-blaster-bank-13-nix test-blaster-ctf-obligations test-blaster-ctf-obligations-nix test-blaster-ctf-optimize test-blaster-ctf-optimize-nix test-blaster-ctf-driver test-blaster-manifest-runner test-blaster-workspace-lock test-blaster-manifest-validator test-blaster-prep-cek-patch test-blaster-residual-eq-lemmas test-blaster-bank09-congruence-probe probe-blaster-bank09-congruence test-blaster-product-optimize test-blaster-product-integrity-structural test-blaster-axiom-allowlist test-blaster-residual-bridges test-blaster-product-path-demo test-blaster-resmoke-baseline test-blaster-print-axioms blaster-status test-blaster-status test-blaster-universal-lift-rebuild test-blaster-universal-lift-rebuild-nix lake-timeout test-run-lake-timeout test-blaster-pin-fidelity test-blaster-direct-matrix-nix audit-cardano-ctf audit-cardano-ctf-upstream compare-ctf06-aiken test-compare-ctf06-aiken compile-aiken-refs test-equivalence compile-examples test-example-sourcemaps update-example-sourcemaps update-golden-sourcemap-candidates audit-golden-sourcemap-candidates generate-locked-fc01-sources test-locked-fc01-sources generate-locked-surface-migration-ledger test-locked-surface-migration-ledger test-locked-surface-reconciliation-schema audit-locked-surface-migration-stage0 audit-locked-surface-migration-ledger generate-phase8-action-ledger test-phase8-action-ledger audit-phase8-action-ledger generate-plutus-v3-abi-pin test-plutus-v3-abi-pin test-locked-surface-write-acl test-cabol-corpus-records verify-site

LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS ?= 1800

COMPILE_EXAMPLES_TIMEOUT_SECONDS ?= 300

MIDNIGHT_BUILD_TIMEOUT_SECONDS ?= 900
MIDNIGHT_TEST_TIMEOUT_SECONDS ?= 180
MIDNIGHT_COMPATIBILITY_TIMEOUT_SECONDS ?= 900
MIDNIGHT_PROOF_ADAPTER_TIMEOUT_SECONDS ?= 1200
MIDNIGHT_PROOF_SERVER_TIMEOUT_SECONDS ?= 1200
MIDNIGHT_RUNTIME_OUTPUT ?= build/midnight-product-runtime
MIDNIGHT_TOOLS_OUTPUT ?= build/midnight-tools
MIDNIGHT_COMPILER_OUTPUT ?= build/midnight-product-cabol
MIDNIGHT_WALLET_SYNC_SECONDS ?= 180
MIDNIGHT_ACCEPTANCE_COMMAND_TIMEOUT_SECONDS ?= 1800
MIDNIGHT_ACCEPTANCE_TOTAL_TIMEOUT_SECONDS ?= 14400
MIDNIGHT_ACCEPTANCE_NETWORK ?= devnet
MIDNIGHT_ACCEPTANCE_INSTALLED_CLI ?= $(MIDNIGHT_COMPILER_OUTPUT)/bin/cabol
MIDNIGHT_ACCEPTANCE_BOARD_SOURCE ?= $(CURDIR)/examples/midnight/privacy_bulletin_board.cabol
MIDNIGHT_ACCEPTANCE_SCALAR_SOURCE ?= $(CURDIR)/test/midnight_product/lifecycle/fixtures/scalar-ledger.cabol
MIDNIGHT_ACCEPTANCE_OUTPUT_DIR ?= $(CURDIR)/build/midnight-product-evidence/$(MIDNIGHT_ACCEPTANCE_NETWORK)
MIDNIGHT_ACCEPTANCE_OUTPUT ?= $(MIDNIGHT_ACCEPTANCE_OUTPUT_DIR)/$(MIDNIGHT_ACCEPTANCE_MODE).json
MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE ?= $(MIDNIGHT_ACCEPTANCE_OUTPUT_DIR)/offline.json
MIDNIGHT_ACCEPTANCE_REPLAY_EVIDENCE ?= $(MIDNIGHT_ACCEPTANCE_OUTPUT_DIR)/replay.json
MIDNIGHT_ACCEPTANCE_DEVNET_EVIDENCE ?= $(CURDIR)/build/midnight-product-evidence/devnet/devnet.json
MIDNIGHT_C1_REPORT ?= build/midnight-c1-public/results.json
MIDNIGHT_MAP_FAMILY_CASES ?= test/midnight_family/fixtures/map_family_cases_v1.json
MIDNIGHT_MAP_FAMILY_REPORT ?= build/midnight-map-family-native/results.json
MIDNIGHT_COMPOSITION_CASES ?= test/midnight_family/composition_driver/map_accounting_cases_v1.json
MIDNIGHT_COMPOSITION_REPORT ?= build/midnight-composition-native/results.json
MIDNIGHT_PRODUCT_RUNTIME_UNIT_TESTS = $(filter-out $(wildcard test/midnight_product/runtime/sdk-*.test.mjs),$(wildcard test/midnight_product/runtime/*.test.mjs))
MIDNIGHT_PRODUCT_MAP_UNIT_TESTS = $(wildcard scripts/test/runtime/c*-map-*.test.mjs)

# Expand user paths from the environment in the shell, never as command text.
export MIDNIGHT_C1_PROFILE MIDNIGHT_C1_PRIVATE_DIR MIDNIGHT_C1_REPORT
export MIDNIGHT_FAMILY_PROFILE MIDNIGHT_FAMILY_PRIVATE_DIR MIDNIGHT_RUNTIME_ROOT
export MIDNIGHT_MAP_FAMILY_CASES MIDNIGHT_MAP_FAMILY_REPORT MIDNIGHT_COMPILER_OUTPUT
export MIDNIGHT_COMPOSITION_PROFILE MIDNIGHT_COMPOSITION_PRIVATE_DIR MIDNIGHT_COMPOSITION_CASES MIDNIGHT_COMPOSITION_REPORT MIDNIGHT_COMPOSITION_BUILD_INFO MIDNIGHT_NATIVE_VERIFIER
export MIDNIGHT_ACCEPTANCE_COMMAND_TIMEOUT_SECONDS MIDNIGHT_ACCEPTANCE_TOTAL_TIMEOUT_SECONDS
export MIDNIGHT_ACCEPTANCE_NETWORK MIDNIGHT_ACCEPTANCE_INSTALLED_CLI
export MIDNIGHT_ACCEPTANCE_BOARD_SOURCE MIDNIGHT_ACCEPTANCE_SCALAR_SOURCE
export MIDNIGHT_ACCEPTANCE_PROFILE MIDNIGHT_ACCEPTANCE_STATE_DIR MIDNIGHT_ACCEPTANCE_PUBLIC_TOOL_CACHE
export MIDNIGHT_ACCEPTANCE_OUTPUT_DIR MIDNIGHT_ACCEPTANCE_OUTPUT
export MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE MIDNIGHT_ACCEPTANCE_REPLAY_EVIDENCE MIDNIGHT_ACCEPTANCE_DEVNET_EVIDENCE
export MIDNIGHT_ACCEPTANCE_WITNESS_CONFIG MIDNIGHT_ACCEPTANCE_WRONG_WITNESS_CONFIG
export MIDNIGHT_ACCEPTANCE_SCENARIOS MIDNIGHT_ACCEPTANCE_SCALAR_SCENARIOS
export MIDNIGHT_RUNTIME_OUTPUT MIDNIGHT_TEST_TIMEOUT_SECONDS MIDNIGHT_COMPATIBILITY_TIMEOUT_SECONDS
export MIDNIGHT_PROOF_SERVER_TIMEOUT_SECONDS
export MIDNIGHT_WALLET_SYNC_PROFILE MIDNIGHT_WALLET_SYNC_SECONDS MIDNIGHT_WALLET_SYNC_METRICS_FILE MIDNIGHT_WALLET_PIPELINE_METRICS_FILE MIDNIGHT_WALLET_APPLY_METRICS_FILE MIDNIGHT_WALLET_REPLAY_METRICS_FILE

.PHONY: build-midnight-product build-midnight-runtime build-midnight-tools test-midnight-product test-midnight-product-unit test-midnight-product-ocaml test-midnight-product-node test-midnight-product-schema test-midnight-product-acceptance-driver test-midnight-product-install test-midnight-product-installed test-midnight-product-sdk test-midnight-product-walkthrough test-midnight-product-replay test-midnight-product-devnet test-midnight-product-preprod verify-midnight-product
.PHONY: test-midnight-product-compatibility
.PHONY: test-midnight-product-ocaml-environment
.PHONY: test-midnight-product-phase-timings
.PHONY: test-midnight-product-phase-cli
.PHONY: test-midnight-wallet-allocation-metrics
.PHONY: midnight-wallet-sync-metrics
.PHONY: test-midnight-wallet-apply-metrics
.PHONY: test-midnight-wallet-replay-observation

define run_midnight_acceptance
	@test -n "$$MIDNIGHT_ACCEPTANCE_PROFILE" && test -n "$$MIDNIGHT_ACCEPTANCE_STATE_DIR" || { echo "Set MIDNIGHT_ACCEPTANCE_PROFILE and MIDNIGHT_ACCEPTANCE_STATE_DIR (outside a checkout)." >&2; exit 2; }
	@mkdir -p "$$(dirname "$$MIDNIGHT_ACCEPTANCE_OUTPUT")"
	@set --; \
	if [ -n "$$MIDNIGHT_ACCEPTANCE_PUBLIC_TOOL_CACHE" ]; then set -- "$$@" --public-tool-cache "$$MIDNIGHT_ACCEPTANCE_PUBLIC_TOOL_CACHE"; fi; \
	timeout --kill-after=30s "$$MIDNIGHT_ACCEPTANCE_TOTAL_TIMEOUT_SECONDS" python3 scripts/test/midnight_product_acceptance.py \
	  --mode $(1) --installed-cli "$$MIDNIGHT_ACCEPTANCE_INSTALLED_CLI" \
	  --profile "$$MIDNIGHT_ACCEPTANCE_PROFILE" --state-dir "$$MIDNIGHT_ACCEPTANCE_STATE_DIR" \
	  --network "$$MIDNIGHT_ACCEPTANCE_NETWORK" --board-source "$$MIDNIGHT_ACCEPTANCE_BOARD_SOURCE" \
	  --scalar-source "$$MIDNIGHT_ACCEPTANCE_SCALAR_SOURCE" --output "$$MIDNIGHT_ACCEPTANCE_OUTPUT" \
	  --command-timeout "$$MIDNIGHT_ACCEPTANCE_COMMAND_TIMEOUT_SECONDS" --total-timeout "$$MIDNIGHT_ACCEPTANCE_TOTAL_TIMEOUT_SECONDS" "$$@" $(2)
endef

##@ Midnight product
.PHONY: midnight-preprod-prepare midnight-preprod-up midnight-preprod-status midnight-preprod-stop

midnight-preprod-prepare: ## Prepare private persistent self-hosted Preprod configuration
	@base="$${MIDNIGHT_PREPROD_BASE:-$$HOME/.local/share/cabol-midnight-preprod}"; \
	python3 scripts/midnight/preprod_stack.py prepare --base "$$base"

midnight-preprod-up: ## Start the prepared Preprod stack; set MIDNIGHT_PREPROD_PULL=1 to pull pinned images
	@base="$${MIDNIGHT_PREPROD_BASE:-$$HOME/.local/share/cabol-midnight-preprod}"; \
	set --; \
	if [ -n "$${MIDNIGHT_PREPROD_WS_NODE:-}" ]; then set -- "$$@" --ws-node "$$MIDNIGHT_PREPROD_WS_NODE"; fi; \
	case "$${MIDNIGHT_PREPROD_PULL:-0}" in \
	  1|true|yes) set -- "$$@" --pull ;; \
	  0|false|no|'') ;; \
	  *) echo "MIDNIGHT_PREPROD_PULL must be 0 or 1." >&2; exit 2 ;; \
	esac; \
	python3 scripts/midnight/preprod_stack.py up --base "$$base" "$$@"

midnight-preprod-status: ## Query live Preprod chain/indexer parity and optional GraphQL WebSocket status
	@base="$${MIDNIGHT_PREPROD_BASE:-$$HOME/.local/share/cabol-midnight-preprod}"; \
	set --; \
	if [ -n "$${MIDNIGHT_PREPROD_WS_NODE:-}" ]; then set -- --ws-node "$$MIDNIGHT_PREPROD_WS_NODE"; fi; \
	python3 scripts/midnight/preprod_stack.py status --base "$$base" "$$@"

midnight-preprod-stop: ## Stop only the owned Preprod stack; keep its persistent data
	@base="$${MIDNIGHT_PREPROD_BASE:-$$HOME/.local/share/cabol-midnight-preprod}"; \
	python3 scripts/midnight/preprod_stack.py stop --base "$$base"

build-midnight-runtime: ## Build the pinned SDK and native runtime closure
	@timeout --kill-after=30s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) nix build --max-jobs 1 --cores 1 .\#midnight-runtime --out-link "$(MIDNIGHT_RUNTIME_OUTPUT)"

build-midnight-tools: ## Build the pinned ZKIR key-generation tool closure (upstream Compact archive)
	@timeout --kill-after=30s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) nix build --max-jobs 1 --cores 1 .\#midnight-tools --out-link "$(MIDNIGHT_TOOLS_OUTPUT)"

midnight-wallet-sync-metrics: ## Observe fresh wallet sync read-only; metrics stay off unless a private sink is supplied
	@test -n "$$MIDNIGHT_WALLET_SYNC_PROFILE" || { echo "Set MIDNIGHT_WALLET_SYNC_PROFILE to an absolute profile path." >&2; exit 2; }
	@test -z "$$MIDNIGHT_WALLET_PIPELINE_METRICS_FILE" || test -n "$$MIDNIGHT_WALLET_SYNC_METRICS_FILE" || { echo "Set MIDNIGHT_WALLET_SYNC_METRICS_FILE when requesting pipeline metrics." >&2; exit 2; }
	@test -z "$$MIDNIGHT_WALLET_APPLY_METRICS_FILE" || { test -n "$$MIDNIGHT_WALLET_SYNC_METRICS_FILE" && test -n "$$MIDNIGHT_WALLET_PIPELINE_METRICS_FILE"; } || { echo "Set MIDNIGHT_WALLET_SYNC_METRICS_FILE and MIDNIGHT_WALLET_PIPELINE_METRICS_FILE when requesting apply metrics." >&2; exit 2; }
	@test -z "$$MIDNIGHT_WALLET_REPLAY_METRICS_FILE" || { test -n "$$MIDNIGHT_WALLET_SYNC_METRICS_FILE" && test -n "$$MIDNIGHT_WALLET_PIPELINE_METRICS_FILE" && test -n "$$MIDNIGHT_WALLET_APPLY_METRICS_FILE"; } || { echo "Set base, pipeline and apply metrics when requesting replay metrics." >&2; exit 2; }
	@test -x "$$MIDNIGHT_RUNTIME_OUTPUT/share/cabol/midnight/node" || { echo "Run make build-midnight-runtime first." >&2; exit 2; }
	@runtime_output="$$(cd "$$MIDNIGHT_RUNTIME_OUTPUT" && pwd -P)" && \
	set --; if [ -n "$$MIDNIGHT_WALLET_SYNC_METRICS_FILE" ]; then set -- --metrics "$$MIDNIGHT_WALLET_SYNC_METRICS_FILE"; fi; \
	if [ -n "$$MIDNIGHT_WALLET_PIPELINE_METRICS_FILE" ]; then set -- "$$@" --pipeline-metrics "$$MIDNIGHT_WALLET_PIPELINE_METRICS_FILE"; fi; \
	if [ -n "$$MIDNIGHT_WALLET_APPLY_METRICS_FILE" ]; then set -- "$$@" --apply-metrics "$$MIDNIGHT_WALLET_APPLY_METRICS_FILE"; fi; \
	if [ -n "$$MIDNIGHT_WALLET_REPLAY_METRICS_FILE" ]; then set -- "$$@" --replay-metrics "$$MIDNIGHT_WALLET_REPLAY_METRICS_FILE"; fi; \
	env -i PATH="$$PATH" timeout --kill-after=10s 210 "$$runtime_output/share/cabol/midnight/node" \
	  scripts/test/midnight_wallet_sync_metrics.mjs "$$runtime_output" "$$MIDNIGHT_WALLET_SYNC_PROFILE" "$$MIDNIGHT_WALLET_SYNC_SECONDS" "$$@"

build-midnight-product: ## Build the installed compiler, ZKIR and SDK closure
	@timeout --kill-after=30s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) nix build --max-jobs 1 --cores 1 .\#cabol --out-link "$(MIDNIGHT_COMPILER_OUTPUT)"

test-midnight-product-ocaml: ## Check CLI, scalar ABI, tools, lifecycle and bundle validation offline
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) dune build -j1 src/cabol.exe
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) dune runtest -j1 test/midnight_product/cli test/midnight_product/abi test/midnight_product/toolchain test/midnight_product/lifecycle
	@env -i PATH="$$PATH" timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) python3 scripts/test/midnight_product_cli.py _build/default/src/cabol.exe examples/midnight/privacy_bulletin_board.cabol test/midnight_product/fixtures/protocol-v1.json

test-midnight-product-phase-timings: ## Check default-off compiler phase timers and package byte preservation offline
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s 120 dune runtest -j1 test/midnight_product/timings

test-midnight-product-phase-cli: ## Check compiler output and artifact bytes across timing modes offline
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s 600 dune runtest -j1 test/midnight_product/phase_cli

test-midnight-product-ocaml-environment: ## Check public OCaml environment isolation with bounded offline mocks
	@env -i PATH="$$PATH" timeout --kill-after=10s 60 python3 -B -m unittest discover -s test/midnight_product/toolchain -p 'test_ocaml_environment.py'

test-midnight-product-node: ## Run runtime unit checks with the pinned installed Node and native lock
	@test -x "$$MIDNIGHT_RUNTIME_OUTPUT/share/cabol/midnight/node" || { echo "Run make build-midnight-runtime first." >&2; exit 1; }
	@runtime_output="$$(cd "$$MIDNIGHT_RUNTIME_OUTPUT" && pwd -P)" && \
	env -i PATH="$$PATH" CABOL_MIDNIGHT_SDK_ROOT="$$runtime_output/share/cabol/midnight" CABOL_TEST_SDK_ROOT="$$runtime_output/share/cabol/midnight/node_modules" CABOL_TEST_LOCK_MODULE="$$runtime_output/share/cabol/midnight/node_modules/fs-ext/fs-ext.js" timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) "$$runtime_output/share/cabol/midnight/node" --import ./test/midnight_product/runtime/test-lock-loader.mjs --test --test-concurrency=1 test/midnight_product/abi/*.test.mjs $(MIDNIGHT_PRODUCT_RUNTIME_UNIT_TESTS) $(MIDNIGHT_PRODUCT_MAP_UNIT_TESTS) test/midnight_product/deploy/deploy.test.mjs test/midnight_product/contract-ops/operations.test.mjs test/midnight_product/contract-ops/package-boundary.test.mjs

.PHONY: test-midnight-kalxas-probe
test-midnight-kalxas-probe: ## Check local Kalxas probe admission, wallet bootstrap and owned-process cleanup offline
	@test -x "$(MIDNIGHT_RUNTIME_OUTPUT)/share/cabol/midnight/node" || { echo "Run make build-midnight-runtime first." >&2; exit 2; }
	@timeout --kill-after=10s 60 "$(MIDNIGHT_RUNTIME_OUTPUT)/share/cabol/midnight/node" --test --test-concurrency=1 test/midnight_product/runtime/kalxas-dust-bootstrap.test.mjs
	@timeout --kill-after=10s 60 python3 -B scripts/test/midnight_kalxas_product_lifecycle_test.py

test-midnight-product-schema: ## Validate frozen positive/negative schemas through production seams offline
	@test -x "$(MIDNIGHT_RUNTIME_OUTPUT)/share/cabol/midnight/node" || { echo "Run make build-midnight-runtime first." >&2; exit 1; }
	@env -i PATH="$$PATH" CABOL_TEST_COMPILER="$(abspath _build/default/src/cabol.exe)" CABOL_TEST_LOCK_MODULE="$(abspath $(MIDNIGHT_RUNTIME_OUTPUT))/share/cabol/midnight/node_modules/fs-ext/fs-ext.js" timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) "$(MIDNIGHT_RUNTIME_OUTPUT)/share/cabol/midnight/node" --import ./test/midnight_product/runtime/test-lock-loader.mjs --test --test-concurrency=1 test/midnight_product/schema/*.test.mjs

test-midnight-product-acceptance-driver: ## Check installed/live gate orchestration with marked mock subprocesses
	@env -i PATH="$$PATH" timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) python3 -m unittest discover -s test/midnight_product/acceptance -p 'test_*.py'

test-midnight-wallet-apply-metrics: ## Check inner wallet timers and Make transport with offline mocks
	@test -x "$$MIDNIGHT_RUNTIME_OUTPUT/share/cabol/midnight/node" || { echo "Run make build-midnight-runtime first." >&2; exit 2; }
	@runtime_output="$$(cd "$$MIDNIGHT_RUNTIME_OUTPUT" && pwd -P)" && \
	env -i PATH="$$PATH" timeout --kill-after=10s 90 "$$runtime_output/share/cabol/midnight/node" --test --test-concurrency=1 test/midnight_product/metrics/*.test.mjs
	@env -i PATH="$$PATH" timeout --kill-after=10s 60 python3 -B -m unittest discover -s test/midnight_product/metrics -p 'test_make*.py'

test-midnight-wallet-replay-observation: ## Check four-stream observation and Make transport with pure offline mocks
	@env -i PATH="$$PATH" timeout --kill-after=10s 60 python3 -B -m unittest discover -s test/midnight_product/metrics -p 'test_*replay*.py'

test-midnight-wallet-allocation-metrics: ## Check allocation classification and observer cleanup with pure offline mocks
	@test -x "$$MIDNIGHT_RUNTIME_OUTPUT/share/cabol/midnight/node" || { echo "Run make build-midnight-runtime first." >&2; exit 2; }
	@env -i PATH="$$PATH" timeout --kill-after=5s 60 "$$MIDNIGHT_RUNTIME_OUTPUT/share/cabol/midnight/node" --test --test-concurrency=1 --test-reporter=tap test/midnight_product/metrics/allocation-metrics.test.mjs

test-midnight-product-installed: ## Check installed SDK singleton and bounded polling cleanup outside the checkout
	@test -x "$(MIDNIGHT_RUNTIME_OUTPUT)/share/cabol/midnight/node" || { echo "Run make build-midnight-runtime first." >&2; exit 1; }
	@env -i PATH="$$PATH" timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) bash scripts/test/midnight_product_installed.sh "$(abspath $(MIDNIGHT_RUNTIME_OUTPUT))"

test-midnight-product-walkthrough: ## Check full source listing, naming, privacy graph and embedded recipe syntax offline
	@timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) python3 scripts/test/midnight_product_walkthrough.py --compiler _build/default/src/cabol.exe

test-midnight-product-unit: ## Run serialized compiler, CLI, runtime and documentation unit checks
	@$(MAKE) --no-print-directory test-midnight-product-ocaml-environment
	@$(MAKE) --no-print-directory test-midnight-product-phase-timings
	@$(MAKE) --no-print-directory test-midnight-product-phase-cli
	@$(MAKE) --no-print-directory test-midnight-product-ocaml
	@$(MAKE) --no-print-directory test-midnight-product-node
	@$(MAKE) --no-print-directory test-midnight-wallet-apply-metrics
	@$(MAKE) --no-print-directory test-midnight-product-schema
	@$(MAKE) --no-print-directory test-midnight-product-acceptance-driver
	@$(MAKE) --no-print-directory test-midnight-product-walkthrough

test-midnight-product-install: export MIDNIGHT_ACCEPTANCE_MODE := offline
test-midnight-product-install: test-midnight-product-installed ## Compile/check installed board and scalar bundles outside the checkout
	$(call run_midnight_acceptance,offline,)

test-midnight-product-sdk: ## Require six SDK composition checks using checked installed board/scalar bundles
	@test -n "$$MIDNIGHT_ACCEPTANCE_STATE_DIR" && test -n "$$MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE" || { echo "Set MIDNIGHT_ACCEPTANCE_STATE_DIR and MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE." >&2; exit 2; }
	@timeout --kill-after=10s "$$MIDNIGHT_TEST_TIMEOUT_SECONDS" python3 scripts/test/midnight_product_sdk.py \
	  --runtime-output "$$MIDNIGHT_RUNTIME_OUTPUT" --installed-cli "$$MIDNIGHT_ACCEPTANCE_INSTALLED_CLI" \
	  --state-dir "$$MIDNIGHT_ACCEPTANCE_STATE_DIR" --offline-evidence "$$MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE" \
	  --timeout "$$MIDNIGHT_TEST_TIMEOUT_SECONDS"

test-midnight-product-replay: export MIDNIGHT_ACCEPTANCE_MODE := replay
test-midnight-product-replay: ## Verify explicit board/scalar scenarios with a local prover; requires offline evidence
	$(call run_midnight_acceptance,replay,--witness-config "$$MIDNIGHT_ACCEPTANCE_WITNESS_CONFIG" --scenarios "$$MIDNIGHT_ACCEPTANCE_SCENARIOS" --scalar-scenarios "$$MIDNIGHT_ACCEPTANCE_SCALAR_SCENARIOS" --prerequisite "$$MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE")

test-midnight-product-devnet: export MIDNIGHT_ACCEPTANCE_MODE := devnet
test-midnight-product-devnet: MIDNIGHT_ACCEPTANCE_NETWORK := devnet
test-midnight-product-devnet: ## Run live devnet board/scalar cycles; requires offline and replay evidence
	$(call run_midnight_acceptance,devnet,--live --witness-config "$$MIDNIGHT_ACCEPTANCE_WITNESS_CONFIG" --wrong-witness-config "$$MIDNIGHT_ACCEPTANCE_WRONG_WITNESS_CONFIG" --scenarios "$$MIDNIGHT_ACCEPTANCE_SCENARIOS" --scalar-scenarios "$$MIDNIGHT_ACCEPTANCE_SCALAR_SCENARIOS" --prerequisite "$$MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE" --prerequisite "$$MIDNIGHT_ACCEPTANCE_REPLAY_EVIDENCE")

test-midnight-product-preprod: export MIDNIGHT_ACCEPTANCE_MODE := preprod
test-midnight-product-preprod: MIDNIGHT_ACCEPTANCE_NETWORK := preprod
test-midnight-product-preprod: ## Run live preprod smoke; requires preprod offline/replay and devnet evidence
	$(call run_midnight_acceptance,preprod,--live --witness-config "$$MIDNIGHT_ACCEPTANCE_WITNESS_CONFIG" --wrong-witness-config "$$MIDNIGHT_ACCEPTANCE_WRONG_WITNESS_CONFIG" --scenarios "$$MIDNIGHT_ACCEPTANCE_SCENARIOS" --scalar-scenarios "$$MIDNIGHT_ACCEPTANCE_SCALAR_SCENARIOS" --prerequisite "$$MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE" --prerequisite "$$MIDNIGHT_ACCEPTANCE_REPLAY_EVIDENCE" --prerequisite "$$MIDNIGHT_ACCEPTANCE_DEVNET_EVIDENCE")

test-midnight-product: ## Run serialized offline product checks and installed SDK checks
	@$(MAKE) --no-print-directory test-midnight-product-unit
	@$(MAKE) --no-print-directory test-midnight-product-installed

test-midnight-product-compatibility: ## Run focused managed/replay/serializer, Cardano and asserted LSP compatibility gates
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=30s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) dune build -j1 test/test_midnight.exe
	@env -i PATH="$$PATH" timeout --kill-after=10s "$$MIDNIGHT_COMPATIBILITY_TIMEOUT_SECONDS" python3 scripts/test/midnight_product_compatibility.py --timeout "$$MIDNIGHT_COMPATIBILITY_TIMEOUT_SECONDS"
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=30s "$$MIDNIGHT_COMPATIBILITY_TIMEOUT_SECONDS" dune runtest -j1 --force test/integration test/lsp

verify-midnight-product: ## Run serial unit/install/compatibility gates; live network gates remain explicit
	@$(MAKE) --no-print-directory test-midnight-product-unit
	@$(MAKE) --no-print-directory test-midnight-product-install
	@$(MAKE) --no-print-directory test-midnight-product-sdk
	@$(MAKE) --no-print-directory test-midnight-product-compatibility
	@timeout --kill-after=30s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) $(MAKE) --no-print-directory test-midnight-cli-tokens
	@timeout --kill-after=30s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) $(MAKE) --no-print-directory test-midnight-unlowered-guard
	@timeout --kill-after=30s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) $(MAKE) --no-print-directory test-property-midnight

##@ Release packaging (v0.9.2)
.PHONY: package-release package-release-check package-vscode

package-release: ## Build portable static release tarball + SHA256SUMS.txt into dist/
	@timeout --kill-after=30s 1800 bash scripts/package_release.sh --version 0.9.2 --out-dir dist

package-release-check: ## Build tarball, extract clean, verify linkage/checksums/version on every binary
	@timeout --kill-after=30s 1800 bash scripts/package_release.sh --version 0.9.2 --out-dir dist --check

package-vscode: ## Validate VS Code extension (0.9.2) and build .vsix into dist/
	@timeout --kill-after=30s 600 python3 scripts/verify_vscode_ext.py --build-vsix --out-dir dist

# Default target
help: ## Show this help message
	@echo "CABOL Compiler - Available targets:"
	@echo ""
	@grep -E '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'
	@echo ""
	@echo "Usage: make <target>"

setup: ## Show how to enter the devshell (dune init would scaffold a new project: L59)
	@echo "This repository uses a Nix flake devshell, not 'dune init'."
	@echo "Run 'direnv allow' (or 'nix develop') to load the OCaml toolchain."

.PHONY: reference-exes
reference-exes: ## Build pinned reference compilers into the stable cache (CABOL_REF_DIR)
	@timeout 14400 bash scripts/reference-exes.sh

.PHONY: test-cabol-38-44-pins
test-cabol-38-44-pins: ## Run the CBL38/CBL44 red-pin suites uncached (r31 re-pins)
	@echo "CBL38/CBL44 red-pin suites: HEAD from this tree, BASE/MAIN via the"
	@echo "make reference-exes cache (test/ref_exe.ml; no hand-set env needed)."
	@echo "CABOL_REVIEW_CLI is defaulted below; CABOL_L38_BASE/CABOL_CBL44_MAIN"
	@echo "resolve via the cache (override with env to point elsewhere)."
	@DUNE_CACHE=disabled timeout 1800 dune build -j 1 src/cabol.exe test/reg_CBL44_perform_control.exe test/reg_CBL38_r4_blockers.exe test/reg_CBL38_r5_blockers.exe test/reg_CBL38_r6_refusal_phase.exe test/reg_CBL38_r7_read_site.exe test/reg_CBL38_homonyms_precedence_unknown.exe test/reg_CBL38_write_precision.exe
	@CABOL_REVIEW_CLI=$$(pwd)/_build/default/src/cabol.exe OUNIT_RUNNER=sequential timeout 900 ./_build/default/test/reg_CBL44_perform_control.exe
	@CABOL_REVIEW_CLI=$$(pwd)/_build/default/src/cabol.exe OUNIT_RUNNER=sequential timeout 900 ./_build/default/test/reg_CBL38_homonyms_precedence_unknown.exe
	@CABOL_REVIEW_CLI=$$(pwd)/_build/default/src/cabol.exe OUNIT_RUNNER=sequential timeout 900 ./_build/default/test/reg_CBL38_r4_blockers.exe
	@CABOL_REVIEW_CLI=$$(pwd)/_build/default/src/cabol.exe OUNIT_RUNNER=sequential timeout 900 ./_build/default/test/reg_CBL38_r5_blockers.exe
	@CABOL_REVIEW_CLI=$$(pwd)/_build/default/src/cabol.exe OUNIT_RUNNER=sequential timeout 900 ./_build/default/test/reg_CBL38_r6_refusal_phase.exe
	@CABOL_REVIEW_CLI=$$(pwd)/_build/default/src/cabol.exe OUNIT_RUNNER=sequential timeout 900 ./_build/default/test/reg_CBL38_r7_read_site.exe
	@CABOL_REVIEW_CLI=$$(pwd)/_build/default/src/cabol.exe OUNIT_RUNNER=sequential timeout 900 ./_build/default/test/reg_CBL38_write_precision.exe

.PHONY: test-cabol-purpose-evidence
# D2 Case 3: the bite suite's genuine-refusal probe compiles CU-229
# (measured 1506 s for 55 tests on 2026-12-02; the 300 s cap trips first).
test-cabol-corpus-records: ## CABOL three-class corpus ledger (ADDENDUM 16): fetch + batteries + check
	@echo "CABOL corpus ledger: sha-verified originals, wire-shape batteries"
	@echo "(default + -O1, approved pluc), self-verifying records check."
	@DUNE_CACHE=disabled dune build -j 1 --profile release src/cabol.exe || { echo "release build FAILED"; exit 1; }; \
	timeout 1200 python3 scripts/fetch_cabol_corpus_originals.py; rc=$$?; \
	if [ $$rc -ne 0 ]; then echo "fetch FAILED"; exit $$rc; fi; \
	rm -f $$(pwd)/_build/cabol-corpus-batteries/battery_results.jsonl; \
	for s in 1 2 3 4; do \
	CABOL_RELEASE_CLI=$$(pwd)/_build/default/src/cabol.exe timeout 4200 python3 scripts/run_cabol_corpus_batteries.py --cabol $$(pwd)/_build/default/src/cabol.exe --resume --shard $$s/4; rc=$$?; \
	if [ $$rc -ne 0 ]; then echo "batteries shard $$s/4 FAILED"; exit $$rc; fi; \
	done; \
	timeout 300 python3 scripts/gen_cabol_corpus_records.py; rc=$$?; \
	if [ $$rc -ne 0 ]; then echo "records gen FAILED"; exit $$rc; fi; \
	timeout 1800 python3 scripts/test_check_cabol_corpus_records.py; rc=$$?; \
	if [ $$rc -ne 0 ]; then echo "bite suite FAILED"; exit $$rc; fi; \
	CABOL_RELEASE_CLI=$$(pwd)/_build/default/src/cabol.exe timeout 7200 python3 scripts/check_cabol_corpus_records.py --results $$(pwd)/_build/cabol-corpus-batteries/battery_results.jsonl --cabol $$(pwd)/_build/default/src/cabol.exe; rc=$$?; \
	if [ $$rc -ne 0 ]; then echo "records check FAILED"; exit $$rc; fi; \
	echo "CABOL corpus ledger gate: PASS"

test-cabol-purpose-evidence: ## CABOL per-purpose evidence (ADDENDUM 12(4)): release CLI + approved pluc
	@echo "CABOL per-purpose evidence: release CLI from this tree, approved pluc,"
	@echo "authentic contexts (scripts/cost/contexts.py), default + -O1, mutants."
	@DUNE_CACHE=disabled dune build -j 1 --profile release src/cabol.exe || { echo "release build FAILED"; exit 1; }; \
	CABOL_RELEASE_CLI=$$(pwd)/_build/default/src/cabol.exe timeout 1800 python3 scripts/test_cabol_purpose_evidence.py --cabol $$(pwd)/_build/default/src/cabol.exe; rc=$$?; \
	DUNE_CACHE=disabled dune build -j 1 @install || { echo "install build FAILED"; exit 1; }; exit $$rc

build: ## Build the CABOL compiler
	@echo "Building CABOL compiler..."
	@dune build

build-lsp: ## Build the CABOL LSP server
	@echo "Building CABOL LSP server..."
	@dune build src/lsp/cabol_lsp_main.exe

lsp: build-lsp ## Run the CABOL LSP server
	@echo "Starting CABOL LSP server..."
	@dune exec cabol-lsp

test: test-adabasic-registration-inventory ## Run all tests, example compiles, and published artifact identity gates
	@echo "Running tests..."
	@$(MAKE) --no-print-directory test-locked-fc01-sources
	# The locked-surface migration ledger gate is retired (user ruling of
	# 2026-10-14; lode/DEBT.md, DEBT-RC-MIGRATION-LEDGER-GATE). Its targets
	# below stay for the historical record and are not part of `make test`.
	@$(MAKE) --no-print-directory test-phase8-action-ledger
	@$(MAKE) --no-print-directory test-plutus-v3-abi-pin
	@$(MAKE) --no-print-directory test-cardalog-corpus-ledger
	@$(MAKE) --no-print-directory test-locked-surface-write-acl
	@dune test
	@$(MAKE) --no-print-directory test-spada
	# H6: recompile+diff the Cardano golden UPLC corpus. Sourcemap goldens
	# (test-golden-sourcemaps) do not cover test/golden/*.uplc.
	@$(MAKE) --no-print-directory test-golden-uplc
	@$(MAKE) --no-print-directory compile-examples
	@$(MAKE) --no-print-directory test-example-sourcemaps
	# The census and parity gates own claims no dune test covers (source
	# inventory, Karda tabular classification, shared-corpus equality). They
	# were outside `make test` and silently rotted while every dune suite
	# stayed green: growing the corpus broke two of them unnoticed on
	# 2026-08-18. Run them here so that cannot happen again.
	@$(MAKE) --no-print-directory test-family-contract-coverage-self-test
	# Refresh the qualification evidence before auditing it. The census
	# recomputes every recorded source digest and fails on drift, so a stale
	# file is caught either way -- regenerating first means the common case
	# (a port changed) is a pass rather than an error telling you to run this.
	@$(MAKE) --no-print-directory test-family-contract-coverage-audit
	@$(MAKE) --no-print-directory test-language-sample-parity-audit
	# Cost harness (lode/language-family/cost-autoresearch-2026-10-13/PLAN.md):
	# its unit tests, the five locked fixtures as one verdict matrix (ruling 5)
	# and one REWARDING accept per language (ruling 13). The two value checks
	# use the installed compilers and the pluc on PATH.
	@$(MAKE) --no-print-directory test-cost-unit
	@dune build @install
	@$(MAKE) --no-print-directory test-adabasic-corpus-records-reverify
	# Lane 94 r31 B7: the corpus release gate runs the LIVE reverify, not
	# only the static --check. The checker refuses without the sha-verified
	# originals cache (no silent network fetch). Slow (~50 min); keep last.
	@$(MAKE) --no-print-directory test-cardalog-corpus-ledger-reverify
	@$(MAKE) --no-print-directory test-cost-fixture-matrix
	@$(MAKE) --no-print-directory test-cost-rewarding-accept
	@$(MAKE) --no-print-directory test-cost-unchecked-user-matrix

generate-locked-fc01-sources: ## Extract the five locked FC01 source fixtures from the Phase 8 authority
	@python3 scripts/test/family/check_locked_fc01_sources.py --write

test-locked-fc01-sources: ## Check that the five locked FC01 fixtures match the Phase 8 authority
	@python3 -m unittest -q scripts/test/family/test_locked_fc01_sources.py
	@python3 scripts/test/family/check_locked_fc01_sources.py

generate-locked-surface-migration-ledger: ## RETIRED 2026-10-14 (historical): regenerate the five-language source-consumer migration denominator
	@python3 scripts/test/family/check_locked_surface_migration_ledger.py --write

test-locked-surface-migration-ledger: ## RETIRED 2026-10-14 (historical, fails on the CardaLog authority): check migration-ledger completeness
	@python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py
	@python3 scripts/test/family/check_locked_surface_migration_ledger.py

test-locked-surface-reconciliation-schema: ## Test the pure Stage 0 reconciliation v2 schema and migration
	@PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 scripts/test/family/test_locked_surface_migration_ledger.py
	@PYTHONDONTWRITEBYTECODE=1 timeout $(LOCKED_SURFACE_OCCURRENCE_TIMEOUT_SECONDS) python3 scripts/test/family/test_locked_surface_occurrence_schema.py

audit-locked-surface-migration-stage0: ## RETIRED 2026-10-14 (historical): require owned dispositions and identified embedded programs
	@python3 scripts/test/family/check_locked_surface_migration_ledger.py --stage0-audit

audit-locked-surface-migration-ledger: ## RETIRED 2026-10-14 (historical): require complete baseline and replacement evidence for every row
	@python3 scripts/test/family/check_locked_surface_migration_ledger.py --audit

generate-phase8-action-ledger: ## Regenerate the 21-row Phase 8 action evidence ledger
	@python3 scripts/test/family/check_phase8_action_ledger.py --write

test-phase8-action-ledger: ## Check the Phase 8 action ledger against the HTML authority
	@python3 -m unittest -q scripts/test/family/test_phase8_action_ledger.py
	@python3 scripts/test/family/check_phase8_action_ledger.py

audit-phase8-action-ledger: ## Require implementation, tests, review, and integration evidence for all actions
	@python3 scripts/test/family/check_phase8_action_ledger.py --audit

generate-plutus-v3-abi-pin: ## Regenerate the locked Plutus V3 boundary pin
	@python3 scripts/test/family/check_plutus_v3_abi_pin.py --write

test-plutus-v3-abi-pin: ## Check the locked Plutus V3 boundary pin and local layout constants
	@python3 -m unittest -q scripts/test/family/test_plutus_v3_abi_pin.py
	@python3 scripts/test/family/check_plutus_v3_abi_pin.py

test-cardalog-corpus-ledger: ## Check the CardaLog ADDENDUM 16 corpus ledger (pins, tallies, wire cites, gaps)
	@timeout 300 python3 scripts/test/family/check_cardalog_corpus_records.py --check

generate-cardalog-corpus-ledger: ## Regenerate the CardaLog corpus tallies + RELEASE-NOTES table
	@timeout 300 python3 scripts/test/family/check_cardalog_corpus_records.py --regen

test-cardalog-corpus-ledger-reverify: ## Live re-verify every corpus battery, refusal, probe, and cite (slow)
	@CARDALOG_ORIG_DIR=$${CARDALOG_ORIG_DIR:-/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/orig-cache} timeout 3000 python3 scripts/test/family/check_cardalog_corpus_records.py --reverify

test-locked-surface-write-acl: ## Check exact first-package ownership and worktree separation
	@python3 -m unittest -q scripts/test/family/test_locked_surface_write_acl.py
	@python3 scripts/test/family/check_locked_surface_write_acl.py

.PHONY: audit-locked-surface-worktrees
audit-locked-surface-worktrees: ## Check this campaign's recorded worktrees exist
	@python3 scripts/test/family/check_locked_surface_write_acl.py --preflight

.PHONY: test-property test-property-pluc test-property-midnight test-property-long test-sha256 test-backend test-common-findlib-link test-ox-d03 test-ox-d03-lsp-cmi-compat test-receipt-r1 test-receipt-r1a1 test-receipt-r1-api-boundary test-receipt-d3-input test-driver-d1 test-driver-d2 test-driver-d3 test-pascard test-pascard-examples examples-pascard check-pascard test-adabasic examples-adabasic test-adabasic-examples test-adabasic-purpose-evidence test-karda test-karda-examples examples-karda test-cardalog cardalog examples-cardalog test-frontends test-language-sample-parity-audit test-language-sample-parity test-language-sample-parity-self-test generate-language-sample-parity check-language-sample-parity-generated test-family-contract-coverage-audit test-family-contract-coverage-self-test test-family-contract-coverage generate-family-contract-coverage check-family-contract-coverage-generated test-adabasic-corpus-records test-adabasic-corpus-records-reverify test-adabasic-checker-corruption-cases generate-adabasic-corpus-records generate-family-site test-fe-worktree-isolation test-glm-dispatch-docs test-glm-four-launchers test-glm-installer test-glm-installed-client install-glm-lane-skill
.PHONY: test-property test-property-pluc test-property-midnight test-property-long test-sha256 test-backend test-common-findlib-link test-ox-d03 test-ox-d03-lsp-cmi-compat test-receipt-r1 test-receipt-r1a1 test-receipt-r1-api-boundary test-receipt-d3-input test-driver-d1 test-driver-d2 test-driver-d3 test-pascard test-pascard-examples examples-pascard check-pascard test-adabasic examples-adabasic test-adabasic-examples test-karda test-karda-examples test-karda-purpose-evidence test-karda-corpus-records generate-karda-corpus-records examples-karda test-cardalog cardalog examples-cardalog test-frontends test-language-sample-parity-audit test-language-sample-parity test-language-sample-parity-self-test generate-language-sample-parity check-language-sample-parity-generated test-family-contract-coverage-audit test-family-contract-coverage-self-test test-family-contract-coverage generate-family-contract-coverage check-family-contract-coverage-generated generate-family-site test-fe-worktree-isolation test-glm-dispatch-docs test-glm-four-launchers test-glm-installer test-glm-installed-client install-glm-lane-skill

test-family-source-sidecar: ## Check private source-output and frozen-policy byte boundaries
	@OUNIT_RUNNER=sequential timeout 120 dune exec -j1 test/family/test_qualification_source_output.exe -- -runner sequential

.PHONY: test-family-source-sidecar test-family-qualification-inputs test-family-qualification-sequence
test-family-qualification-inputs: ## Check private source/artifact input joins and file boundaries
	@OUNIT_RUNNER=sequential timeout --kill-after=10s 120 dune exec -j1 test/family/test_qualification_candidate_inputs.exe -- -runner sequential

test-family-qualification-sequence: ## Check frozen-preview sequencing without compiler execution
	@timeout 120 python3 -B scripts/test/family/test_qualification_sequence.py
.PHONY: test-family-qualification-envelope check-family-qualification-envelope run-family-qualification-candidate
run-family-qualification-candidate: ## Retain frozen-policy observations and an unaccepted live D123 candidate pair
	@timeout --kill-after=30s 1200 dune build -j1 test/family/test_live_d123_composition.exe
	@timeout --kill-after=30s 4800 python3 -B scripts/test/family/run_qualification_candidate.py --expected-commit "$${CABOL_FAMILY_EXPECTED_COMMIT:?set reviewed source commit}" --proposed-rows "$${CABOL_FAMILY_PROPOSED_ROWS:?set unaccepted proposed levels}" --output "$${CABOL_FAMILY_QUALIFICATION_OUTPUT:?set new exclusive output directory}"

test-family-qualification-envelope: ## Test strict private qualification inputs without accepting evidence
	@timeout 120 python3 -B scripts/test/family/test_qualification_envelope.py

check-family-qualification-envelope: ## Validate a complete UNACCEPTED candidate and retained publisher outcome
	@timeout 300 python3 -B scripts/test/family/qualification_envelope.py --candidate "$${CABOL_FAMILY_QUALIFICATION_CANDIDATE:?set candidate directory}" --expected-commit "$${CABOL_FAMILY_QUALIFICATION_COMMIT:?set reviewed commit}" --expected-tree "$${CABOL_FAMILY_QUALIFICATION_TREE:?set reviewed staged tree}"

.PHONY: preview-family-qualification
preview-family-qualification: ## Write an exclusive UNACCEPTED family document preview
	@timeout 120 python3 scripts/test/family/qualification_preview.py --proposed-rows "$${CABOL_FAMILY_PROPOSED_ROWS:?set proposed rows path}" --observations "$${CABOL_FAMILY_SOURCE_OBSERVATIONS:?set source observations path}" --output "$${CABOL_FAMILY_PREVIEW_OUTPUT:?set new temporary output path}"

test-family-contract-coverage-audit: ## Audit the compact C32 family census
	@timeout 300 python3 scripts/test/family/check_family_contract_coverage.py --audit

test-family-contract-coverage-self-test: ## Run C32 semantic and structural self-tests
	@timeout 300 python3 scripts/test/family/check_karda_corpus_records.py --check
	@timeout 300 python3 scripts/test/family/check_family_contract_coverage.py --self-test
	@timeout 300 python3 scripts/test/family/check_adabasic_corpus_records.py --check
	@$(MAKE) --no-print-directory test-pascard-corpus-records
	@$(MAKE) --no-print-directory test-pascard-gap-refusal
	@timeout 300 python3 -m unittest -q scripts/test/family/test_family_contract_coverage.py
	@timeout 120 python3 scripts/test/family/test_qualification_join.py
	@timeout 120 python3 scripts/test/family/test_qualification_preview.py
	# The ZCode/GLM lane dispatch tooling is retired (user ruling of
	# 2026-10-14; lode/DEBT.md, DEBT-RC-GLM-LANE-TESTS). Its tests left this
	# chain: test-glm-dispatch-docs, test_glm_lane_dispatch.sh,
	# test-glm-four-launchers, test-glm-installer, test_glm_canary_env.sh and
	# test-fe-worktree-isolation. The targets and scripts stay for the record.
	@timeout 120 bash scripts/test/family/test_family_diagnostic_protocol.sh

test-glm-dispatch-docs: ## RETIRED 2026-10-14 (GLM lane tooling, historical): Check every tracked live Markdown GLM dispatch example
	@timeout 30 python3 -m unittest -q scripts/test/family/test_glm_dispatch_docs.py
	@timeout 30 python3 scripts/test/family/check_glm_dispatch_docs.py --repo .

.PHONY: test-glm-test-diagnostics
test-glm-test-diagnostics: ## RETIRED 2026-10-14 (GLM lane tooling, historical): Verify paired lifecycle failure diagnostics with Bash 3 and 5
	@timeout 30 bash scripts/test/family/test_glm_test_diagnostics.sh
	@timeout 30 /bin/bash scripts/test/family/test_glm_test_diagnostics.sh

GLM_TEST_BASH ?= bash
.PHONY: test-glm-post-mock-cleanup test-glm-test-cleanup-registration
test-glm-post-mock-cleanup: ## RETIRED 2026-10-14 (GLM lane tooling, historical): Prove completed release and timeout during post-mock lock retirement
	@timeout --kill-after=15s 270 $(GLM_TEST_BASH) scripts/test/family/test_glm_post_mock_cleanup.sh

test-glm-test-cleanup-registration: ## RETIRED 2026-10-14 (GLM lane tooling, historical): Prove exited-process registration and live identity controls
	@timeout --kill-after=2s 40 $(GLM_TEST_BASH) scripts/test/family/test_glm_test_cleanup_registration.sh

test-glm-cleanup-observation: ## RETIRED 2026-10-14 (GLM lane tooling, historical): Check process observation failures and retained cleanup evidence
	@timeout --kill-after=5s 30 $(GLM_TEST_BASH) scripts/test/family/test_glm_cleanup_observation.sh

.PHONY: test-glm-cleanup-observation

test-glm-four-launchers: test-glm-test-diagnostics test-glm-test-cleanup-registration test-glm-post-mock-cleanup test-glm-cleanup-observation ## RETIRED 2026-10-14 (GLM lane tooling, historical): Prove all concurrent GLM launchers bound and reap every lane
	@timeout --kill-after=15s 600 $(GLM_TEST_BASH) scripts/test/family/test_glm_four_launchers.sh

test-glm-installer: ## RETIRED 2026-10-14 (GLM lane tooling, historical): Prove glm-lane installation is serialized and interruption-safe
	@timeout 60 bash scripts/test/family/test_glm_lane_installer.sh

test-glm-installed-client: ## RETIRED 2026-10-14 (GLM lane tooling, historical): Verify and mock-dispatch through the installed glm-lane client
	@timeout 30 bash scripts/test/family/test_glm_lane_installed_client.sh

install-glm-lane-skill: ## RETIRED 2026-10-14 (GLM lane tooling, historical): Refresh the installed glm-lane client from the reviewed repo skill
	@bash .grok/skills/glm-lane/scripts/install-reviewed-skill.sh

test-fe-worktree-isolation: ## RETIRED 2026-10-14 (GLM lane tooling, historical): Verify exact task worktrees and one live FE writer per worktree
	@timeout 180 bash scripts/test/family/test_fe_worktree_isolation.sh
	@if test -x /bin/bash \
	  && /bin/bash -c 'test "$${BASH_VERSINFO[0]}" -eq 3'; then \
	  timeout 180 /bin/bash scripts/test/family/test_fe_worktree_isolation.sh; \
	fi

test-family-contract-coverage: ## Require every family implementation to reach L4
	@timeout 300 python3 scripts/test/family/check_family_contract_coverage.py --completeness || { code=$$?; test $$code -eq 1; echo "Make maps valid incomplete census to exit 2" >&2; exit 2; }

generate-family-site: ## Rebuild docs/family-site/portfolio.html and binding.html
	@python3 scripts/generate_family_site_portfolio.py
	@python3 scripts/generate_family_site_binding.py

generate-family-contract-coverage: ## Generate the C32 report and bounded document blocks
	@timeout 300 python3 scripts/test/family/check_family_contract_coverage.py --generate

check-family-contract-coverage-generated: ## Check C32 generated report and document blocks
	@timeout 300 python3 scripts/test/family/check_family_contract_coverage.py --check-generated

.PHONY: test-register-numbers
test-register-numbers: ## Check language-family registers have no duplicate rule numbers
	@python3 -m unittest -q scripts/test/family/test_register_collision_renumber.py
	@python3 scripts/test/family/check_register_numbers.py

PROPERTY_SEED ?= 0xCAB0
PROPERTY_FAST_COUNT ?= 24
PROPERTY_MIDNIGHT_COUNT ?= 59
PROPERTY_DIRECT_COUNT ?= 9
PROPERTY_INVALID_COUNT ?= 56
PROPERTY_LONG_COUNT ?= 118
PROPERTY_LONG_INVALID_COUNT ?= 112
PROPERTY_TARGET ?= MIDNIGHT-ZKIR-V1
PROPERTY_BACKEND ?= official-direct-zkir
PROPERTY_SHRINK_LIMIT ?= 0
PROPERTY_REPLAY_ROOT ?= $(CURDIR)/_build/property-replays
PROPERTY_RUN_ID := $(shell date -u +%Y%m%dT%H%M%SZ)
PROPERTY_REPLAY_DIR ?= $(PROPERTY_REPLAY_ROOT)/$(PROPERTY_RUN_ID)
GENERATED_PROPERTY = dune exec -j1 test/property/test_generated_properties.exe --
GENERATED_PROPERTY_BASE_FLAGS = --seed $(PROPERTY_SEED) --shrink-limit $(PROPERTY_SHRINK_LIMIT) --target $(PROPERTY_TARGET) --backend-mode $(PROPERTY_BACKEND)

test-property: ## Run the fast deterministic property profile
	@echo "Running fast property profile..."
	@dune exec test/property/test_compiler_properties.exe
	@$(GENERATED_PROPERTY) $(GENERATED_PROPERTY_BASE_FLAGS) --count $(PROPERTY_FAST_COUNT) --property all

test-property-pluc: ## Run pluc-required Cardano structural checks
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@echo "Running pluc-backed property profile..."
	@$(MAKE) --no-print-directory test-pluc-parse
	@echo "Full pluc accept/reject integration remains in test-pluc-integration / test-o3-correctness."

MIDNIGHT_AUDIT_OUT ?= build/midnight-official-audit

.PHONY: midnight-official-audit
midnight-official-audit: ## Drive official-direct gates with the real pinned zkir CLI (requires CABOL_MIDNIGHT_OFFICIAL_ZKIR)
ifndef CABOL_MIDNIGHT_OFFICIAL_ZKIR
	$(error CABOL_MIDNIGHT_OFFICIAL_ZKIR must point at the pinned zkir binary (ledger-8 b355195, crate 2.1.0))
endif
	@mkdir -p "$(MIDNIGHT_AUDIT_OUT)"
	@dune build src/midnight_audit/
	@dune exec src/midnight_audit/midnight_official_audit.exe -- test/golden/midnight/pure_hash_commitment/pure_hash_commitment.cabol "$(MIDNIGHT_AUDIT_OUT)" "$(CABOL_MIDNIGHT_OFFICIAL_ZKIR)"; rc=$$?; echo "audit exit=$$rc (non-zero = fail-closed: audit failed or proof-runner gate unavailable)"; exit $$rc

.PHONY: test-midnight-proof-adapter
test-midnight-proof-adapter: ## Build and run the locked Rust proof-adapter unit tests in its dedicated Nix shell
	@timeout --kill-after=30s $(MIDNIGHT_PROOF_ADAPTER_TIMEOUT_SECONDS) nix develop .\#midnight-proof-adapter -c bash scripts/midnight/test-proof-adapter.sh

.PHONY: build-midnight-proof-server
build-midnight-proof-server: ## Build the pinned upstream Midnight proof-server binary with locked Cargo dependencies
	@nix develop .\#midnight-proof-adapter -c bash scripts/midnight/build-proof-server.sh

.PHONY: build-midnight-native-verifier
build-midnight-native-verifier: ## Build official native ledger contract-proof verification
	@nix develop .\#midnight-proof-adapter -c python3 scripts/midnight/build-native-verifier.py

.PHONY: test-midnight-map-transcripts
test-midnight-map-transcripts: ## Run focused Midnight map binding and builder-control tests sequentially
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=30s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) dune build -j1 test/midnight_map_transcript/test_binding.exe test/midnight_map_transcript/test_builder_controls.exe
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) _build/default/test/midnight_map_transcript/test_binding.exe -runner sequential
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) _build/default/test/midnight_map_transcript/test_builder_controls.exe -runner sequential

.PHONY: test-midnight-family-ocaml
test-midnight-family-ocaml: ## Check typed Midnight family admission and public source commands offline
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) dune build -j 1 src/cabol.exe src/adabasic/adabasic_main.exe src/pascard/pascard_main.exe src/karda/karda_main.exe src/cardalog/cardalog_main.exe test/cardalog/test_midnight_syntax.exe
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) dune runtest -j 1 test/midnight_family
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s 60 _build/default/test/cardalog/test_midnight_syntax.exe -runner sequential
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s 300 python3 scripts/test/midnight_family_cli.py

.PHONY: test-midnight-family-native
test-midnight-family-native: ## Compile and prove the five Boolean references with configured real tools
	@test -n "$(MIDNIGHT_FAMILY_PROFILE)" -a -n "$(MIDNIGHT_RUNTIME_ROOT)" || { echo "Set MIDNIGHT_FAMILY_PROFILE and MIDNIGHT_RUNTIME_ROOT; a running proof server is required." >&2; exit 2; }
	@timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) dune build -j 1 src/cabol.exe src/adabasic/adabasic_main.exe src/pascard/pascard_main.exe src/karda/karda_main.exe src/cardalog/cardalog_main.exe
	@timeout --kill-after=30s 900 python3 scripts/test/midnight_family_native.py --profile "$(MIDNIGHT_FAMILY_PROFILE)" --runtime-root "$(MIDNIGHT_RUNTIME_ROOT)" --report build/midnight-family-native/results.json

.PHONY: test-midnight-privacy-family-native
test-midnight-privacy-family-native: ## Compile, execute and locally prove the five privacy references
	@test -n "$(MIDNIGHT_FAMILY_PROFILE)" -a -n "$(MIDNIGHT_RUNTIME_ROOT)" -a -n "$(MIDNIGHT_FAMILY_PRIVATE_DIR)" || { echo "Set MIDNIGHT_FAMILY_PROFILE, MIDNIGHT_RUNTIME_ROOT and a fresh MIDNIGHT_FAMILY_PRIVATE_DIR outside Git." >&2; exit 2; }
	@timeout --kill-after=10s $(MIDNIGHT_TEST_TIMEOUT_SECONDS) dune build -j 1 src/cabol.exe src/adabasic/adabasic_main.exe src/pascard/pascard_main.exe src/karda/karda_main.exe src/cardalog/cardalog_main.exe
	@timeout --kill-after=30s 1500 python3 scripts/test/midnight_privacy_family_native.py --profile "$(MIDNIGHT_FAMILY_PROFILE)" --runtime-root "$(MIDNIGHT_RUNTIME_ROOT)" --private-dir "$(MIDNIGHT_FAMILY_PRIVATE_DIR)" --report build/midnight-privacy-family-native/results.json --command-timeout 240 --total-timeout 1400

# The frozen C1 artifact/audit driver remains available as
# scripts/test/midnight_c1_public_qualification.py with its matching compiler.
# Current public routes qualify their own production ABI, including provenance.
.PHONY: test-midnight-c1-public
test-midnight-c1-public: ## Compile and locally prove the current opt-in CABOL C1 map package
	@test -n "$$MIDNIGHT_C1_PROFILE" -a -n "$$MIDNIGHT_RUNTIME_ROOT" -a -n "$$MIDNIGHT_C1_PRIVATE_DIR" || { echo "Set MIDNIGHT_C1_PROFILE, MIDNIGHT_RUNTIME_ROOT and a fresh MIDNIGHT_C1_PRIVATE_DIR outside Git." >&2; exit 2; }
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) dune build -j1 src/cabol.exe test/midnight_product/map_promotion/descriptor.exe
	@timeout --kill-after=30s 1500 python3 scripts/test/midnight_map_family_native.py --cases "$$MIDNIGHT_MAP_FAMILY_CASES" --language cabol --descriptor-checker _build/default/test/midnight_product/map_promotion/descriptor.exe --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --profile "$$MIDNIGHT_C1_PROFILE" --private-dir "$$MIDNIGHT_C1_PRIVATE_DIR" --report "$$MIDNIGHT_C1_REPORT" --total-timeout 1400

.PHONY: test-midnight-map-family-native
test-midnight-map-family-native: ## Compile and locally prove the five approved public map source forms
	@test -n "$$MIDNIGHT_FAMILY_PROFILE" -a -n "$$MIDNIGHT_RUNTIME_ROOT" -a -n "$$MIDNIGHT_FAMILY_PRIVATE_DIR" || { echo "Set MIDNIGHT_FAMILY_PROFILE, MIDNIGHT_RUNTIME_ROOT and a fresh MIDNIGHT_FAMILY_PRIVATE_DIR outside Git." >&2; exit 2; }
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) dune build -j1 src/cabol.exe src/adabasic/adabasic_main.exe src/pascard/pascard_main.exe src/karda/karda_main.exe src/cardalog/cardalog_main.exe test/midnight_product/map_promotion/descriptor.exe
	@timeout --kill-after=30s 1800 python3 scripts/test/midnight_map_family_native.py --cases "$$MIDNIGHT_MAP_FAMILY_CASES" --descriptor-checker _build/default/test/midnight_product/map_promotion/descriptor.exe --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --profile "$$MIDNIGHT_FAMILY_PROFILE" --private-dir "$$MIDNIGHT_FAMILY_PRIVATE_DIR" --report "$$MIDNIGHT_MAP_FAMILY_REPORT" --total-timeout 1700

.PHONY: test-midnight-composition-native
test-midnight-composition-native: ## Compile and locally prove checked Uint64 map credit and debit
	@test -n "$$MIDNIGHT_COMPOSITION_PROFILE" -a -n "$$MIDNIGHT_RUNTIME_ROOT" -a -n "$$MIDNIGHT_COMPOSITION_PRIVATE_DIR" -a -n "$$MIDNIGHT_NATIVE_VERIFIER" || { echo "Set MIDNIGHT_COMPOSITION_PROFILE, MIDNIGHT_RUNTIME_ROOT, MIDNIGHT_NATIVE_VERIFIER and a fresh MIDNIGHT_COMPOSITION_PRIVATE_DIR outside Git." >&2; exit 2; }
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) dune build -j1 src/cabol.exe src/adabasic/adabasic_main.exe src/pascard/pascard_main.exe src/karda/karda_main.exe src/cardalog/cardalog_main.exe test/midnight_product/map_promotion/descriptor.exe
	@set --; if [ -n "$$MIDNIGHT_COMPOSITION_BUILD_INFO" ]; then set -- --build-info "$$MIDNIGHT_COMPOSITION_BUILD_INFO"; fi; \
	timeout --kill-after=30s 1800 python3 scripts/test/midnight_composition_native.py --cases "$$MIDNIGHT_COMPOSITION_CASES" --descriptor-checker _build/default/test/midnight_product/map_promotion/descriptor.exe --native-verifier "$$MIDNIGHT_NATIVE_VERIFIER" --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --profile "$$MIDNIGHT_COMPOSITION_PROFILE" --private-dir "$$MIDNIGHT_COMPOSITION_PRIVATE_DIR" --report "$$MIDNIGHT_COMPOSITION_REPORT" --total-timeout 1700 "$$@"

.PHONY: test-midnight-transfer-native
test-midnight-transfer-native: ## Compile and locally prove checked atomic map transfers
	@test -n "$$MIDNIGHT_TRANSFER_PROFILE" -a -n "$$MIDNIGHT_RUNTIME_ROOT" -a -n "$$MIDNIGHT_TRANSFER_PRIVATE_DIR" -a -n "$$MIDNIGHT_NATIVE_VERIFIER" || { echo "Set MIDNIGHT_TRANSFER_PROFILE, MIDNIGHT_RUNTIME_ROOT, MIDNIGHT_NATIVE_VERIFIER and a fresh MIDNIGHT_TRANSFER_PRIVATE_DIR outside Git." >&2; exit 2; }
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) dune build -j1 src/cabol.exe test/midnight_product/map_promotion/descriptor.exe
	timeout --kill-after=15s 600 python3 scripts/test/midnight_transfer_native.py --case "$${MIDNIGHT_TRANSFER_CASE:-c4}" --cli _build/default/src/cabol.exe --descriptor-checker _build/default/test/midnight_product/map_promotion/descriptor.exe --native-verifier "$$MIDNIGHT_NATIVE_VERIFIER" --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --profile "$$MIDNIGHT_TRANSFER_PROFILE" --private-dir "$$MIDNIGHT_TRANSFER_PRIVATE_DIR"

.PHONY: test-midnight-composition-family-native
test-midnight-composition-family-native: ## Replay privacy/map and both transfer scenarios across all five languages
	@test -n "$$MIDNIGHT_COMPOSITION_PROFILE" -a -n "$$MIDNIGHT_RUNTIME_ROOT" -a -n "$$MIDNIGHT_COMPOSITION_PRIVATE_DIR" -a -n "$$MIDNIGHT_NATIVE_VERIFIER" || { echo "Set MIDNIGHT_COMPOSITION_PROFILE, MIDNIGHT_RUNTIME_ROOT, MIDNIGHT_NATIVE_VERIFIER and a fresh MIDNIGHT_COMPOSITION_PRIVATE_DIR outside Git." >&2; exit 2; }
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) dune build -j1 src/cabol.exe src/adabasic/adabasic_main.exe src/pascard/pascard_main.exe src/karda/karda_main.exe src/cardalog/cardalog_main.exe test/midnight_product/map_promotion/descriptor.exe
	timeout --kill-after=15s 1900 python3 -u scripts/test/midnight_composition_family_native.py --native-verifier "$$MIDNIGHT_NATIVE_VERIFIER" --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --profile "$$MIDNIGHT_COMPOSITION_PROFILE" --private-dir "$$MIDNIGHT_COMPOSITION_PRIVATE_DIR"

.PHONY: test-midnight-vector-native
test-midnight-vector-native: ## Compile and locally prove fixed Uint64 pair inputs
	@test -n "$$MIDNIGHT_VECTOR_PROFILE" -a -n "$$MIDNIGHT_RUNTIME_ROOT" -a -n "$$MIDNIGHT_VECTOR_PRIVATE_DIR" -a -n "$$MIDNIGHT_NATIVE_VERIFIER" || { echo "Set MIDNIGHT_VECTOR_PROFILE, MIDNIGHT_RUNTIME_ROOT, MIDNIGHT_NATIVE_VERIFIER and a fresh MIDNIGHT_VECTOR_PRIVATE_DIR outside Git." >&2; exit 2; }
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) dune build -j1 src/cabol.exe test/midnight_product/map_promotion/descriptor.exe
	timeout --kill-after=15s 600 python3 scripts/test/midnight_vector_native.py --source test/midnight_family/vector_boundary/bounded_vector_working_return.cabol --cli _build/default/src/cabol.exe --descriptor-checker _build/default/test/midnight_product/map_promotion/descriptor.exe --native-verifier "$$MIDNIGHT_NATIVE_VERIFIER" --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --profile "$$MIDNIGHT_VECTOR_PROFILE" --private-dir "$$MIDNIGHT_VECTOR_PRIVATE_DIR"

.PHONY: test-midnight-map-drivers
test-midnight-map-drivers: ## Check actual driver validation and owned-process cleanup offline
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s 180 python3 test/midnight_family/map_driver/test_map_driver.py
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s 180 python3 test/midnight_family/installed_driver/test_installed_driver.py
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s 180 python3 test/midnight_product/acceptance/test_map_chain_cycle.py
	@timeout --kill-after=10s 60 python3 -B scripts/test/midnight_product_installed_test.py

.PHONY: test-midnight-family-installed
test-midnight-family-installed: ## Check all five installed CLI identities and read-only Boolean source routes
	@test -n "$$MIDNIGHT_COMPILER_OUTPUT" -a -n "$$MIDNIGHT_RUNTIME_ROOT" || { echo "Set MIDNIGHT_COMPILER_OUTPUT and MIDNIGHT_RUNTIME_ROOT (package output root)." >&2; exit 2; }
	@timeout --kill-after=10s 900 python3 scripts/test/midnight_family_installed.py --install-root "$$MIDNIGHT_COMPILER_OUTPUT" --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --report build/midnight-family-installed/results.json

.PHONY: test-midnight-product-installed-sources
test-midnight-product-installed-sources: ## Check all 35 installed source routes without profiles, compilation or proofs
	@test -n "$$MIDNIGHT_COMPILER_OUTPUT" -a -n "$$MIDNIGHT_RUNTIME_ROOT" -a -n "$$MIDNIGHT_INSTALLED_PRIVATE_DIR" || { echo "Set compiler/runtime outputs and a fresh MIDNIGHT_INSTALLED_PRIVATE_DIR outside Git for source-check logs." >&2; exit 2; }
	@timeout --kill-after=10s 180 python3 -u scripts/test/midnight_product_installed.py --source-checks-only --install-root "$$MIDNIGHT_COMPILER_OUTPUT" --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --private-dir "$$MIDNIGHT_INSTALLED_PRIVATE_DIR" --report "$${MIDNIGHT_INSTALLED_REPORT:-build/midnight-product-installed-sources/results.json}" --command-timeout 10 --total-timeout 170

.PHONY: test-midnight-product-installed-proofs
test-midnight-product-installed-proofs: ## Prove native product slices through immutable installed family CLIs and check ledger readbacks
	@test -n "$$MIDNIGHT_COMPILER_OUTPUT" -a -n "$$MIDNIGHT_RUNTIME_ROOT" -a -n "$$MIDNIGHT_INSTALLED_PROFILE" -a -n "$$MIDNIGHT_INSTALLED_PRIVATE_DIR" || { echo "Set MIDNIGHT_COMPILER_OUTPUT, MIDNIGHT_RUNTIME_ROOT (share/cabol/midnight), MIDNIGHT_INSTALLED_PROFILE and a fresh MIDNIGHT_INSTALLED_PRIVATE_DIR outside Git." >&2; exit 2; }
	@timeout --kill-after=15s 3700 python3 -u scripts/test/midnight_product_installed.py --install-root "$$MIDNIGHT_COMPILER_OUTPUT" --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --profile "$$MIDNIGHT_INSTALLED_PROFILE" --private-dir "$$MIDNIGHT_INSTALLED_PRIVATE_DIR" --report "$${MIDNIGHT_INSTALLED_REPORT:-build/midnight-product-installed/results.json}"

.PHONY: test-midnight-product-guarded-proofs
test-midnight-product-guarded-proofs: ## Replay installed C7/C8 native proofs and rejection controls across all five languages
	@test -n "$$MIDNIGHT_COMPILER_OUTPUT" -a -n "$$MIDNIGHT_RUNTIME_ROOT" -a -n "$$MIDNIGHT_INSTALLED_PROFILE" -a -n "$$MIDNIGHT_INSTALLED_PRIVATE_DIR" -a -n "$$MIDNIGHT_NATIVE_VERIFIER" || { echo "Set compiler/runtime outputs, MIDNIGHT_INSTALLED_PROFILE, MIDNIGHT_NATIVE_VERIFIER and a fresh MIDNIGHT_INSTALLED_PRIVATE_DIR outside Git." >&2; exit 2; }
	@/bin/bash -p scripts/test/midnight_ocaml_env.sh timeout --kill-after=10s $(MIDNIGHT_BUILD_TIMEOUT_SECONDS) dune build -j1 test/midnight_product/map_promotion/descriptor.exe
	@timeout --kill-after=15s 3700 python3 -u scripts/test/midnight_composition_family_native.py --case c7 --case c8 --install-root "$$MIDNIGHT_COMPILER_OUTPUT" --native-verifier "$$MIDNIGHT_NATIVE_VERIFIER" --runtime-root "$$MIDNIGHT_RUNTIME_ROOT" --profile "$$MIDNIGHT_INSTALLED_PROFILE" --private-dir "$$MIDNIGHT_INSTALLED_PRIVATE_DIR" --total-timeout 3600

.PHONY: test-midnight-unlowered-guard
test-midnight-unlowered-guard: ## Fail if any retired generic unlowered fallback token appears in official Midnight emission (MZK-O)
	@dune build --build-dir=_build_midnight -j 1 src/cabol.exe
	@bash scripts/test/midnight_unlowered_guard.sh

.PHONY: test-midnight-cli-tokens
test-midnight-cli-tokens: build-midnight-tools ## Assert midnight CLI failure pre-checks exit 1 with stable machine tokens (MZK-N G1)
	@dune build --build-dir=_build_midnight -j 1 src/cabol.exe
	@CABOL_MIDNIGHT_DEFAULT_PROFILE="$(abspath $(MIDNIGHT_TOOLS_OUTPUT))/share/cabol/midnight/profiles/preprod.json" CABOL_MIDNIGHT_INSTALLED_TOOLS="$(abspath $(MIDNIGHT_TOOLS_OUTPUT))/share/cabol/midnight/tools.json" bash scripts/test/midnight_cli_machine_tokens.sh

test-property-midnight: ## Run Midnight artifact/privacy property checks and retain replay files
	@echo "Running Midnight property profile..."
	@echo "Writing replay artifacts to $(PROPERTY_REPLAY_DIR)"
	@rm -rf "$(PROPERTY_REPLAY_DIR)/proof-runner" "$(PROPERTY_REPLAY_DIR)/direct-comparison" "$(PROPERTY_REPLAY_DIR)/invalid"
	@mkdir -p "$(PROPERTY_REPLAY_DIR)/proof-runner" "$(PROPERTY_REPLAY_DIR)/direct-comparison" "$(PROPERTY_REPLAY_DIR)/invalid"
	@$(GENERATED_PROPERTY) $(GENERATED_PROPERTY_BASE_FLAGS) --count $(PROPERTY_MIDNIGHT_COUNT) --property midnight-proof-runner-replay-schema --replay-output "$(PROPERTY_REPLAY_DIR)/proof-runner"
	@$(GENERATED_PROPERTY) $(GENERATED_PROPERTY_BASE_FLAGS) --property midnight-proof-runner-replay-file --replay-input "$(PROPERTY_REPLAY_DIR)/proof-runner"
	@dune exec -j1 src/cabol.exe -- replay --replay-json "$(PROPERTY_REPLAY_DIR)/proof-runner"
	@$(GENERATED_PROPERTY) $(GENERATED_PROPERTY_BASE_FLAGS) --count $(PROPERTY_DIRECT_COUNT) --property midnight-direct-comparison-machine-schema --replay-output "$(PROPERTY_REPLAY_DIR)/direct-comparison"
	@$(GENERATED_PROPERTY) $(GENERATED_PROPERTY_BASE_FLAGS) --property midnight-direct-comparison-replay-file --replay-input "$(PROPERTY_REPLAY_DIR)/direct-comparison"
	@dune exec -j1 src/cabol.exe -- replay --replay-json "$(PROPERTY_REPLAY_DIR)/direct-comparison"
	@$(GENERATED_PROPERTY) $(GENERATED_PROPERTY_BASE_FLAGS) --count $(PROPERTY_INVALID_COUNT) --property generated-model-invalid-replays --replay-output "$(PROPERTY_REPLAY_DIR)/invalid"
	@$(GENERATED_PROPERTY) $(GENERATED_PROPERTY_BASE_FLAGS) --property generated-model-invalid-replay-file --replay-input "$(PROPERTY_REPLAY_DIR)/invalid"
	@dune exec -j1 src/cabol.exe -- replay --replay-json "$(PROPERTY_REPLAY_DIR)/invalid"

test-property-long: ## Run the high-count local/nightly property profile and retain replay files
	@echo "Running long property profile..."
	@echo "Writing replay artifacts to $(PROPERTY_REPLAY_DIR)"
	@$(MAKE) --no-print-directory test-property PROPERTY_FAST_COUNT=$(PROPERTY_LONG_COUNT)
	@$(MAKE) --no-print-directory test-property-midnight PROPERTY_MIDNIGHT_COUNT=$(PROPERTY_LONG_COUNT) PROPERTY_INVALID_COUNT=$(PROPERTY_LONG_INVALID_COUNT) PROPERTY_REPLAY_DIR="$(PROPERTY_REPLAY_DIR)/midnight"
	@$(GENERATED_PROPERTY) $(GENERATED_PROPERTY_BASE_FLAGS) --count $(PROPERTY_LONG_COUNT) --property midnight-proof-runner-replay-determinism
	@$(GENERATED_PROPERTY) $(GENERATED_PROPERTY_BASE_FLAGS) --count $(PROPERTY_LONG_INVALID_COUNT) --property generated-model-invalid-replay-determinism

# Midnight (MIDNIGHT-ZKIR-V1) examples go through `cabol check`, not
# `cabol compile`: product compile shells out to the provisioned ZKIR
# toolchain and profile (proof server, wallet, pinned tool binary; see
# USAGE.md "Profile, state directory, and deadlines"), which no local or
# CI gate can provide. `check` still runs the full offline pipeline the
# gate exists to cover -- parse, validation, typecheck, IR lowering, ABI
# and exec-IR render, and executor-template validation -- and is the same
# offline surface scripts/test/midnight_product_cli.py asserts.
# USER RULING D2 exemptions (Cases 1, 3, 4): corpus units whose sealed
# ledger row carries a non-null "uncompilable" reason in
# cabol-ledger/records.jsonl are skipped dynamically -- the exemption list
# is read from the ledger at gate time, so any other failing example still
# fails loudly (currently CU-063 + CU-085 [CBL-82] and CU-229
# [BE-UPLC-DEPTH], each printed as EXEMPT with its sealed reason).
# examples/midnight/r7_ledger_loop.cabol is exempt explicitly below:
# MIDNIGHT-PRODUCT-INPUT Boolean scalar outside the promoted input
# subset (persists with CABOL_MIDNIGHT_MAP_READS=1); the contract is
# covered by test/test_midnight_ledger_loop.ml instead.
compile-examples: ## Compile (Cardano) / offline-check (Midnight) every contract under examples/ (CI gate)
	@echo "Compiling examples/..."
	@pass=0; fail=0; timeouts=0; exempt=0; failures=""; \
	exempt_list=$$(python3 -c 'import json; recs=[json.loads(l) for l in open("examples/corpus-idiomatic/cardano-2026-08-29/cabol-ledger/records.jsonl") if l.strip()]; print("\n".join(r["artifact"]+chr(9)+(r["uncompilable"] or "") for r in recs if r.get("uncompilable") and r.get("artifact")))'); \
	for f in $$(find examples -name "*.cabol" -type f | sort); do \
		reason=$$(printf '%s\n' "$$exempt_list" | awk -F'\t' -v f="$$f" '$$1==f{sub(/^[^\t]*\t/,""); print}'); \
		if [ -n "$$reason" ]; then \
			exempt=$$((exempt + 1)); \
			echo "⊘ $$f (EXEMPT: uncompilable $$reason)"; \
			continue; \
		fi; \
		if [ "$$f" = "examples/midnight/r7_ledger_loop.cabol" ]; then \
			exempt=$$((exempt + 1)); \
			echo "⊘ $$f (EXEMPT: MIDNIGHT-PRODUCT-INPUT Boolean scalar outside the promoted input subset, persists with CABOL_MIDNIGHT_MAP_READS=1; verified 17/17 in test/test_midnight_ledger_loop.ml)"; \
			continue; \
		fi; \
		rm -rf /tmp/_cabol_example.uplc; \
		verb="compile"; out="-o /tmp/_cabol_example.uplc -O 1"; \
		if grep -q "COMPILER-TARGET\. *MIDNIGHT-ZKIR-V1" "$$f"; then verb="check"; out=""; fi; \
		timeout $(COMPILE_EXAMPLES_TIMEOUT_SECONDS) dune exec --no-build cabol -- $$verb "$$f" $$out >/dev/null 2>&1; \
		rc=$$?; \
		if [ $$rc -eq 0 ]; then \
			pass=$$((pass + 1)); \
		elif [ $$rc -eq 124 ]; then \
			fail=$$((fail + 1)); timeouts=$$((timeouts + 1)); \
			failures="$$failures\n  ⏱ $$f (TIMEOUT after $(COMPILE_EXAMPLES_TIMEOUT_SECONDS)s)"; \
		else \
			fail=$$((fail + 1)); \
			failures="$$failures\n  ✗ $$f"; \
		fi; \
	done; \
	echo "examples: $$pass passed, $$fail failed ($$timeouts timeouts), $$exempt exempt"; \
	if [ $$fail -gt 0 ]; then \
		printf "$$failures\n"; \
		exit 1; \
	fi

test-unit: ## Fast unit layer: parser+validation suites (M60: test/unit holds no tests)
	@echo "Running unit tests (parser/validation suites)..."
	@dune build -j1 _build/default/test/test_validation.exe _build/default/test/test_pic_parsing.exe _build/default/test/test_error_ranges.exe
	@OUNIT_RUNNER=sequential _build/default/test/test_validation.exe
	@OUNIT_RUNNER=sequential _build/default/test/test_pic_parsing.exe
	@OUNIT_RUNNER=sequential _build/default/test/test_error_ranges.exe

test-sha256: ## Run shared SHA-256 API tests
	@dune exec test/test_sha256.exe

.PHONY: test-digest-provider
test-digest-provider: ## Check shared digests and Midnight file statuses in native and bytecode modes
	@timeout --kill-after=30s 600 dune build --no-config --cache=disabled -j 1 test/midnight_product/digest_provider/test_digest_provider.exe test/midnight_product/digest_provider/test_digest_provider.bc
	@timeout --kill-after=10s 120 _build/default/test/midnight_product/digest_provider/test_digest_provider.exe
	@timeout --kill-after=10s 120 ocamlrun -I "$(abspath _build/default/src/common)" _build/default/test/midnight_product/digest_provider/test_digest_provider.bc

test-backend: ## Run cabol.backend tests (Mock + compile_from_cps fixtures)
	@echo "Running backend tests (test/backend)..."
	@dune build @test/backend/runtest --force

.PHONY: test-uplc-diff-fuzz
test-uplc-diff-fuzz: ## Differential UPLC evaluator fuzz vs pluc/aiken (UPLC_FUZZ_CASES/UPLC_FUZZ_SEED overrides)
	@timeout 900 nix develop -c dune exec -j 1 -- test/test_uplc_eval_diff_fuzz.exe -runner sequential

test-common-findlib-link: ## Verify installed common/CPS/UPLC/backend/Midnight APIs externally
	@timeout 600 bash scripts/test/family/test_common_findlib_link.sh

test-ox-d03: ## OX-D03 fail-closed CLI type-error tests; LSP CMI-compat retired manual-only
	@timeout 1200 dune build src/cabol.exe test/test_ox_d03_type_errors.exe
	@CABOL_OX_D03_CLI="$(CURDIR)/_build/default/src/cabol.exe" timeout 1200 dune exec test/test_ox_d03_type_errors.exe -- -runner sequential

# RETIRED by explicit D1 ruling (USER RULING D1 = Option A, 2026-12-02;
# ADDENDUM 15, lode/SUBSTRATE_OVERVIEW.md:253-256: the OCaml libraries are
# internal; the release surface is the CLI plus the UPLC artifacts it
# writes). Kept as a manual diagnostic only; not part of any gate. Still
# pins September base 5c83d2d5b — do NOT re-attach without a D1 re-ruling.
test-ox-d03-lsp-cmi-compat: ## (RETIRED) manual-only LSP CMI-compat diagnostic
	@timeout 1200 bash scripts/test_ox_d03_lsp_cmi_compat.sh

test-receipt-r1: ## Run strict typed receipt identity tests
	@timeout 1200 dune build @install test/family/test_receipt_r1.exe
	@timeout 1200 dune exec test/family/test_receipt_r1.exe -- -runner sequential

test-receipt-r1a1: ## Run typed route-profile and binding tests
	@timeout 1200 dune build test/family/test_receipt_r1a1.exe
	@timeout 1200 dune exec test/family/test_receipt_r1a1.exe -- -runner sequential

test-receipt-r1-api-boundary: ## Verify the installed family-evidence API boundary
	@timeout 600 bash scripts/test/family/test_receipt_r1_api_boundary.sh

test-receipt-d3-input: ## Seal complete R2/R3/R4 facts for D3 publication
	@timeout 1200 dune build @install test/family/test_receipt_d3_input.exe
	@timeout 1200 dune exec test/family/test_receipt_d3_input.exe -- -runner sequential
	@timeout 600 bash scripts/test/family/test_receipt_r1_api_boundary.sh

test-driver-d1: ## Run D1 manifest, discovery, and path-planning tests
	@timeout 1200 dune build test/family_driver/test_driver_d1.exe
	@timeout 1200 dune exec test/family_driver/test_driver_d1.exe -- -runner sequential
	@timeout 1200 dune build @install
	@! rg -L -uu --files _build/install/default/lib/cabol/family_driver | rg 'driver_d1_core'
	@! rg -L -uu -a -n 'test\.compile|Test_profiles|Driver_d1_core_testable' _build/install/default/lib/cabol/family_driver

test-driver-d2: ## Run D2 bounded process, signal, and cleanup tests
	@timeout 1200 dune build test/family_driver/test_driver_d2.exe test/family_driver/d2_helper.exe
	@timeout 1200 dune exec test/family_driver/test_driver_d2.exe -- -runner sequential
	@timeout 1200 dune build @install
	@test -f _build/install/default/lib/cabol/family_driver/driver_d2.mli
	@test "$$(find -L _build/install/default/lib/cabol/family_driver -type f | wc -l | tr -d ' ')" -gt 0
	@! rg -L -uu --files _build/install/default/lib/cabol/family_driver | rg 'driver_d[12]_core|d2_helper|test_profiles|test_driver_d2'
	@! rg -L -uu -a -n 'test\.compile|Driver_d2_core_testable|D2_HELPER' _build/install/default/lib/cabol/family_driver
	@timeout 600 bash scripts/test/family/test_driver_d2_api_boundary.sh

test-driver-d3: ## Run D3 atomic receipt-last publication tests
	@timeout 1200 dune build test/family_driver/test_driver_d3.exe test/family_driver/d2_helper.exe
	@timeout 1200 dune exec test/family_driver/test_driver_d3.exe -- -runner sequential
	@timeout 1200 dune build @install
	@test -f _build/install/default/lib/cabol/family_driver/driver_d3.mli
	@! rg -L -uu --files _build/install/default/lib/cabol/family_driver | rg 'driver_d[123]_core|d2_helper|test_profiles|test_driver_d3'
	@! rg -L -uu -a -n 'test\.publish|Synthetic_evidence|Driver_d3_core_testable' _build/install/default/lib/cabol/family_driver
	@timeout 600 bash scripts/test/family/test_driver_d3_api_boundary.sh

test-kernel: ## Run cabol.kernel unit tests (KERN-001/002a/003/004/005/006/007a/008a/009a)
	@echo "Running kernel tests (test/kernel)..."
	@dune build @test/kernel/runtest --force

test-ox-d04-live-chain: ## Verify the Mithril-certified Plutus V3 live-chain corpus
	@python3 scripts/test/kernel/test_ox_d04_qualification.py
	@python3 lode/critical-review/ox-d04-live-chain-conformance-2026-09-02/verify_provenance.py
	@dune build test/kernel/test_ox_d04_live_chain.exe
	@dune exec test/kernel/test_ox_d04_live_chain.exe
	@$(MAKE) --no-print-directory test-ox-d04-installed-api

test-ox-d04-installed-api: ## Compile and run an external client against installed cabol.kernel
	@timeout 600 bash scripts/test/kernel/test_ox_d04_installed_api.sh

test-ox-d04-extractor-package: ## Check the preserved official-ledger extractor package (requires cabal)
	@timeout 300 bash scripts/test/kernel/test_ox_d04_extractor_package.sh

test-pascard: ## Run cabol.pascard Gate 3 (locked source→Ep_compile→backend + smoke)
	@echo "Running PasCard smoke tests (test/pascard)..."
	@OUNIT_RUNNER=sequential dune build -j 1 @test/pascard/runtest --force

.PHONY: pascard
pascard: ## Build the pascard CLI (public_name pascard; also via make install)
	@dune build src/pascard/pascard_main.exe
	@echo "Built: _build/default/src/pascard/pascard_main.exe"
	@echo "Run:   dune exec -- pascard …   |   after 'make install': pascard …"

# FAM-1 retirement (lane l88): decision-blocked sources are excluded from
# the compile/check gates until the controller picks their rewrite (lane
# report DECISIONS NEEDED, decisions-1b/dispatch-3/gap-4 drafts). Each file
# rejoins its gate with its kept rewrite; the exclusion is explicit so the
# gate keeps checking everything decided.
PASCARD_DECISION_BLOCKED_EXAMPLES = \
  examples/pascard/canonical_claim_v2.pascard \
  examples/pascard/canonical_recovery_vault.pascard \
  examples/pascard/shared_paid_to.pascard
PASCARD_DECISION_BLOCKED_PORTS = \
  examples/family/contracts/FC02-hello-owner/pascard/port.pascard \
  examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard \
  examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard \
  examples/family/contracts/FC05-vault-claim-cancel/pascard/claim.pascard \
  examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard
PASCARD_GATE_EXAMPLES = $(filter-out $(PASCARD_DECISION_BLOCKED_EXAMPLES),$(wildcard examples/pascard/*.pascard))
PASCARD_GATE_PORTS = $(filter-out $(PASCARD_DECISION_BLOCKED_PORTS),$(wildcard examples/family/contracts/*/pascard/*.pascard))

examples-pascard: pascard ## Compile decided examples/pascard/*.pascard via pascard CLI (locked surface; excludes legacy/ + decision-blocked)
	@echo "Compiling examples/pascard/ (locked product surface)..."
	@for f in $(PASCARD_GATE_EXAMPLES); do \
		base=$$(basename "$$f"); \
		echo "  $$f → /tmp/pascard_ex_$${base}.uplc"; \
		dune exec -- pascard compile "$$f" \
		  -o "/tmp/pascard_ex_$${base}.uplc" || exit 1; \
	done
	@echo OK

check-pascard: pascard ## pascard check decided current-surface examples and family ports
	@echo "Checking current-surface PasCard (decided examples, family ports)..."
	@for f in $(PASCARD_GATE_EXAMPLES) $(PASCARD_GATE_PORTS) test/family/locked_fc01/*.pascard; do \
		dune exec -- pascard check "$$f" || exit 1; \
	done
	@echo OK
# NOTE (lane 49, P3; lane 88, FAM-1): the retired v1 fixtures under
# test/pascard/fixtures/ (accept, c01_*, require_*, ...) are deliberately
# NOT listed here: they refuse with PASC-CLI-LEGACY-RETIRE by design,
# pinned as expected refusals in test/pascard/test_rt_p1_legacy_retire.ml
# and test/pascard/test_l31_legacy_fence.ml (run under make test-pascard).
# The retired narrowing/script-record fixtures (vesting_narrowing,
# vesting_script_record) are likewise NOT listed: the retired routes
# refuse with PASC-SURFACE-RETIRED by design, pinned in
# test/pascard/test_parse_route_ownership.ml.

test-pascard-examples: examples-pascard ## Gate: examples/pascard compile (depends on examples-pascard)

.PHONY: spada
spada: ## Build the spada CLI (public_name spada)
	@dune build src/spada/spada_main.exe
	@echo "Built: _build/default/src/spada/spada_main.exe"

.PHONY: test-spada examples-spada check-spada
test-spada: ## Run SPADA suites (parse/check/flow/VC/lower)
	@echo "Running SPADA tests (test/spada)..."
	@OUNIT_RUNNER=sequential dune build -j 1 @test/spada/runtest --force

examples-spada: spada ## Compile every examples/spada/*.ada + Hydra DOOM payout via spada CLI
	@echo "Compiling examples/spada/ ..."
	@for f in examples/spada/*.ada examples/hydra_doom/payout_invariants.ada; do \
		base=$$(basename "$$f"); \
		echo "  $$f -> /tmp/spada_ex_$${base}.uplc"; \
		dune exec -- spada compile "$$f" \
		  -o "/tmp/spada_ex_$${base}.uplc" || exit 1; \
	done
	@echo OK

check-spada: spada ## spada check every examples/spada/*.ada + Hydra DOOM payout
	@echo "Checking SPADA examples..."
	@for f in examples/spada/*.ada examples/hydra_doom/payout_invariants.ada; do \
		dune exec -- spada check "$$f" || exit 1; \
	done
	@echo OK

.PHONY: objuplc
objuplc: ## Build the objuplc CLI (public_name objuplc)
	@dune build src/obj_uplc/obj_uplc_main.exe
	@echo "Built: _build/default/src/obj_uplc/obj_uplc_main.exe"

.PHONY: test-objuplc examples-objuplc check-objuplc
test-objuplc: ## Run Obj-uplC suites (parse/check/lower)
	@echo "Running Obj-uplC tests (test/obj_uplc)..."
	@OUNIT_RUNNER=sequential dune build -j 1 @test/obj_uplc/runtest --force

examples-objuplc: objuplc ## Compile every examples/obj_uplc/*.m + Hydra DOOM payout via objuplc CLI
	@echo "Compiling examples/obj_uplc/ ..."
	@for f in examples/obj_uplc/*.m examples/hydra_doom/payout_invariants.m; do \
		base=$$(basename "$$f"); \
		echo "  $$f -> /tmp/objuplc_ex_$${base}.uplc"; \
		dune exec -- objuplc compile "$$f" \
		  -o "/tmp/objuplc_ex_$${base}.uplc" || exit 1; \
	done
	@echo OK

check-objuplc: objuplc ## objuplc check every examples/obj_uplc/*.m + Hydra DOOM payout
	@echo "Checking Obj-uplC examples..."
	@for f in examples/obj_uplc/*.m examples/hydra_doom/payout_invariants.m; do \
		dune exec -- objuplc check "$$f" || exit 1; \
	done
	@echo OK

.PHONY: test-pascard-corpus-records
test-pascard-corpus-records: ## Mechanically check every PasCard corpus record (B3a checker)
	@timeout 900 python3 scripts/test/pascard/check_corpus_records.py

.PHONY: test-pascard-checker-bite
test-pascard-checker-bite: pascard ## 30-case checker bite regression (review r31 Q2, kept in tree)
	@PASCARD_CLI="$(CURDIR)/_build/default/src/pascard/pascard_main.exe" \
	 PASCARD_BIN="$(CURDIR)/_build/default/src/pascard/pascard_main.exe" \
	 timeout 3600 python3 scripts/test/pascard/checker_bite_regression.py \
	   "$(CURDIR)" scripts/test/pascard/checker_bite_evidence.tsv

.PHONY: test-pascard-gap-refusal
test-pascard-gap-refusal: pascard ## Every RECORDED-GAP unit must refuse `pascard compile` (r31 N1)
	@PASCARD_BIN="$(CURDIR)/_build/default/src/pascard/pascard_main.exe" \
	 timeout 280 python3 scripts/test/pascard/check_gap_refusal.py

.PHONY: test-pascard-purpose-evidence
test-pascard-purpose-evidence: ## Plutus V3 purpose accept/reject evidence via pinned pluc (ADDENDUM 12(4))
	@echo "Running PasCard purpose evidence (test/pascard/test_purpose_evidence)..."
	@PASCARD_PUBLIC_CLI="$(CURDIR)/_build/default/src/pascard/pascard_main.exe" \
	 PASCARD_WORKSPACE_ROOT="$(CURDIR)" \
	 OUNIT_RUNNER=sequential dune exec -j 1 test/pascard/test_purpose_evidence.exe

examples-adabasic: ## Compile every examples/adabasic/*.abas via adabasic CLI
	@echo "Compiling examples/adabasic/..."
	@for f in examples/adabasic/*.abas; do \
		base=$$(basename "$$f"); \
		echo "  $$f → /tmp/adabasic_ex_$${base}.uplc"; \
		dune exec -- adabasic compile "$$f" -o "/tmp/adabasic_ex_$${base}.uplc" || exit 1; \
	done
	@echo OK

test-adabasic-examples: examples-adabasic ## Gate: examples/adabasic compile (depends on examples-adabasic)

.PHONY: test-adabasic-registration-inventory

test-adabasic-registration-inventory: ## Verify complete AdaBasic test registrations without building
	@env -i PATH="$$PATH" timeout --kill-after=5s 30 python3 -B -m unittest discover -s test/adabasic -p 'test_dune_registration_*.py'

test-adabasic: test-adabasic-registration-inventory ## Run cabol.adabasic prototype smoke + examples (Gate 4)
	@echo "Running AdaBasic smoke tests (test/adabasic)..."
	@OUNIT_RUNNER=sequential dune build -j 1 @test/adabasic/runtest --force
	@$(MAKE) --no-print-directory examples-adabasic

test-adabasic-purpose-evidence: ## ADDENDUM 12(4) release evidence: one tracked program per purpose + R1 via CLI and pluc
	@command -v pluc >/dev/null 2>&1 || { echo "ERROR: pluc is required for test-adabasic-purpose-evidence" >&2; exit 1; }
	@echo "Running AdaBasic purpose evidence (CLI + pluc, default and -O1)..."
	@DUNE_CACHE=disabled OUNIT_RUNNER=sequential dune build -j 1 src/adabasic/adabasic_main.exe test/adabasic/test_adabasic_purpose_evidence.exe --force
	@DUNE_CACHE=disabled OUNIT_RUNNER=sequential dune exec -j 1 test/adabasic/test_adabasic_purpose_evidence.exe

test-adabasic-corpus-records: ## Check every AdaBasic corpus unit record mechanically (coverage gate)
	@timeout 300 python3 scripts/test/family/check_adabasic_corpus_records.py --check

test-adabasic-corpus-records-reverify: ## Self-verifying gate: re-run every FAITHFUL/PARTIAL battery + gap refusals + capability probes (release gate)
	@timeout 2800 python3 scripts/test/family/check_adabasic_corpus_records.py --check --reverify

test-adabasic-checker-corruption-cases: ## Corruption regression: every checker self-verification rule must catch its mutant (no git use; backup/restore)
	@timeout 2800 python3 scripts/test/family/adabasic_checker_corruption_cases.py

generate-adabasic-corpus-records: ## Regenerate AdaBasic corpus tallies + RELEASE-NOTES table from the ledger
	@timeout 300 python3 scripts/test/family/check_adabasic_corpus_records.py --regen

test-karda: ## Run cabol.karda prototype smoke (Gate 4)
	@echo "Running Karda smoke tests (test/karda)..."
	@OUNIT_RUNNER=sequential dune build -j 1 @test/karda/runtest --force

examples-karda: ## Compile every examples/karda/*.karda via karda CLI
	@echo "Compiling examples/karda/..."
	@dune build src/karda/karda_main.exe
	@for f in examples/karda/*.karda; do \
		base=$$(basename "$$f"); \
		echo "  $$f → /tmp/karda_ex_$${base}.uplc"; \
		dune exec -- karda compile "$$f" -o "/tmp/karda_ex_$${base}.uplc" || exit 1; \
	done
	@echo OK

test-karda-examples: examples-karda ## Gate: examples/karda compile (depends on examples-karda)

test-karda-corpus-records: ## Check every Karda corpus unit record mechanically (coverage gate)
	@DUNE_CACHE=disabled dune build -j 1 @install
	@timeout 300 python3 scripts/test/family/check_karda_corpus_records.py --check
	@timeout 1500 python3 scripts/test/family/check_karda_corpus_records.py --check --reverify

generate-karda-corpus-records: ## Regenerate Karda corpus tallies + RELEASE-NOTES table from the ledger
	@timeout 300 python3 scripts/test/family/check_karda_corpus_records.py --regen

test-karda-purpose-evidence: ## Plutus V3 purpose accept/reject release evidence (ADDENDUM 12(4))
	@echo "Running Karda purpose evidence (test_karda_purpose_evidence)..."
	@dune build -j 1 src/karda/karda_main.exe test/karda/test_karda_purpose_evidence.exe
	@KARDA_PURPOSE_CLI="$(CURDIR)/_build/default/src/karda/karda_main.exe" \
	 KARDA_PURPOSE_SRC_SHARED_SIGNER="$(CURDIR)/examples/karda/shared_signer.karda" \
	 KARDA_PURPOSE_SRC_MINT="$(CURDIR)/examples/karda/purpose_mint.karda" \
	 KARDA_PURPOSE_SRC_CERTIFY="$(CURDIR)/examples/karda/purpose_certify.karda" \
	 KARDA_PURPOSE_SRC_REWARD="$(CURDIR)/examples/karda/purpose_reward.karda" \
	 KARDA_PURPOSE_SRC_VOTE="$(CURDIR)/examples/karda/purpose_vote.karda" \
	 KARDA_PURPOSE_SRC_PROPOSE="$(CURDIR)/examples/karda/purpose_propose.karda" \
	 KARDA_PURPOSE_SRC_ALWAYS_ACCEPT="$(CURDIR)/examples/karda/always_accept.karda" \
	 OUNIT_RUNNER=sequential dune exec -j 1 test/karda/test_karda_purpose_evidence.exe -- -runner sequential

test-cardalog: ## Run cabol.cardalog prototype smoke (Gate 4) + examples compile
	@echo "Running CardaLog smoke tests (test/cardalog)..."
	@OUNIT_RUNNER=sequential dune build -j 1 @test/cardalog/runtest --force
	@$(MAKE) --no-print-directory examples-cardalog

test-cardalog-purpose-evidence: ## Lane 94 r26 ADDENDUM 12(4) per-purpose evidence on authentic V3 encodings
	@echo "Running CardaLog per-purpose evidence (release CLI + pinned pluc)..."
	@DUNE_CACHE=disabled OUNIT_RUNNER=sequential dune exec -j 1 test/cardalog/test_purpose_evidence.exe --force

.PHONY: cardalog
cardalog: ## Build the cardalog CLI (public_name cardalog; also via make install)
	@dune build src/cardalog/cardalog_main.exe
	@echo "Built: _build/default/src/cardalog/cardalog_main.exe"
	@echo "Run:   dune exec -- cardalog …   |   after 'make install': cardalog …"

examples-cardalog: cardalog ## Compile every examples/cardalog/*.clog via cardalog CLI
	@echo "Compiling examples/cardalog/..."
	@for f in examples/cardalog/*.clog; do \
		base=$$(basename "$$f"); \
		echo "  $$f → /tmp/cardalog_ex_$${base}.uplc"; \
		dune exec -- cardalog compile "$$f" -o "/tmp/cardalog_ex_$${base}.uplc" || exit 1; \
	done
	@echo OK

.PHONY: test-sibling-corpus-flat
test-sibling-corpus-flat: ## Check O3 sibling deployments against the strict 16 KiB Flat limit
ifndef FAMILY_BIN_DIR
	@timeout 1500 dune build -j 1 src/pascard/pascard_main.exe src/karda/karda_main.exe src/adabasic/adabasic_main.exe src/cardalog/cardalog_main.exe
endif
	@timeout 5400 python3 -B scripts/test/family/check_corpus_flat.py $(if $(FAMILY_BIN_DIR),--bin-dir "$(FAMILY_BIN_DIR)")

test-frontends: ## Run all FE smokes (pascard + adabasic + karda + cardalog)
	@echo "Running all frontend smoke suites..."
	@$(MAKE) --no-print-directory test-pascard
	@$(MAKE) --no-print-directory test-adabasic
	@$(MAKE) --no-print-directory test-karda
	@$(MAKE) --no-print-directory test-cardalog

test-language-sample-parity-audit: ## GREEN Phase 0 schema/truthfulness audit and public sample probes
	@timeout 1200 python3 scripts/test/family/check_language_sample_parity.py --audit

test-language-sample-parity: ## Intentionally RED until all sixteen required cells are public examples
	@timeout 1200 python3 scripts/test/family/check_language_sample_parity.py --completeness

test-language-sample-parity-self-test: ## Run structural mutation and expected-RED checker self-tests
	@timeout 1200 bash scripts/test/family/test_language_sample_parity.sh

generate-language-sample-parity: ## Generate the Phase 0 sample parity Markdown view
	@timeout 1200 python3 scripts/test/family/check_language_sample_parity.py --generate

check-language-sample-parity-generated: ## Check generated sample parity Markdown byte identity
	@timeout 1200 python3 scripts/test/family/check_language_sample_parity.py --check-generated

.PHONY: test-class-a-family
test-class-a-family: ## Repeat-build UPLC identity on CABOL family fixtures (M4)
	@echo "Running CABOL family fixture repeat-build identity..."
	@bash lode/language-family/m4/scripts/class-a-family-fixtures.sh \
		"$${CLASS_A_OUT:-.scratch/class-a-family}"

.PHONY: test-family-frozen-data test-family-l4-route-runner test-family-l4-public-compile
test-family-frozen-data: ## Retain exact tagged JSON and PluC argv bytes for every vector
	@timeout 600 dune exec test/family/test_family_frozen_data.exe -- -runner sequential

test-family-l4-route-runner: ## Bind the exact forty-route census to production authorities
	@timeout 600 dune exec test/family/test_l4_public_route_runner.exe -- -runner sequential

test-family-l4-public-compile: ## Exact installed four-language D1 compile-profile contract
	@echo "Running exact installed family compile-profile gate..."
	@dune build @install
	@timeout 1200 bash scripts/test/family/test_l4_public_compile_profiles.sh

test-integration: ## Run integration tests only
	@echo "Running integration tests..."
	@dune test test/integration

test-contracts: ## Test compilation of all sample contracts
	@echo "Testing compilation of sample contracts..."
	@fail=0; \
	for f in test/contracts/*.cabol; do \
		echo "Compiling $$f..."; \
		dune exec cabol -- compile --stdout "$$f" > /dev/null && echo "  ✓ Success" || { echo "  ✗ Failed"; fail=1; }; \
	done; \
	exit $$fail

test-parser: ## Test parser with sample CABOL files
	@echo "Testing parser..."
	@fail=0; \
	for f in test/contracts/*.cabol; do \
		echo "Parsing $$f..."; \
		dune exec cabol -- parse "$$f" > /dev/null && echo "  ✓ Success" || { echo "  ✗ Failed"; fail=1; }; \
	done; \
	exit $$fail

test-cps: ## Test CPS transformation
	@echo "Testing CPS transformation..."
	@fail=0; \
	for f in test/contracts/*.cabol; do \
		echo "CPS transform $$f..."; \
		dune exec cabol -- cps "$$f" > /dev/null && echo "  ✓ Success" || { echo "  ✗ Failed"; fail=1; }; \
	done; \
	exit $$fail

test-ast: ## Test AST generation
	@echo "Testing AST generation..."
	@fail=0; \
	for f in test/contracts/*.cabol; do \
		echo "AST for $$f..."; \
		dune exec cabol -- ast "$$f" > /dev/null && echo "  ✓ Success" || { echo "  ✗ Failed"; fail=1; }; \
	done; \
	exit $$fail

test-field-paths: ## Debug field path extraction
	@echo "Testing field path extraction..."
	@if [ -z "$(FILE)" ]; then \
		echo "Testing with test_flat_group.cabol..."; \
		dune exec src/test_field_paths.exe -- test_flat_group.cabol; \
	else \
		echo "Testing with $(FILE)..."; \
		dune exec src/test_field_paths.exe -- "$(FILE)"; \
	fi

install: ## Install cabol + public binaries (cabol, pascard, cabol-lsp, …)
	@echo "Installing cabol package (includes public_name pascard CLI)..."
	@dune install
	@echo "Installed binaries include: cabol, pascard (when package cabol is installed)"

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

# Development targets
dev: ## Start development mode with auto-rebuild
	@make watch

# Removed old test targets - see test-parser, test-cps, test-uplc below

# Sourcemap golden tests
test-golden-sourcemaps: ## Test sourcemap generation against golden files
	@echo "Testing sourcemap generation against golden files..."
	@./scripts/test_golden_sourcemaps.sh

.PHONY: test-golden-uplc update-golden-uplc
test-golden-uplc: ## Recompile sources and fail if test/golden/*.uplc differs
	@echo "Recompiling and diffing golden UPLC corpus..."
	@./scripts/check_golden_uplc.sh

update-golden-uplc: ## Rewrite test/golden/*.uplc from current compiler output
	@echo "Updating golden UPLC corpus from current compiler..."
	@CABOL_GOLDEN_UPDATE=1 ./scripts/check_golden_uplc.sh

test-example-sourcemaps: ## Verify every published example UPLC/map pair is tracked and current
	@./scripts/test_example_sourcemaps.sh

update-example-sourcemaps: ## Regenerate all published example UPLC/map pairs
	@./scripts/update_all_sourcemaps.sh --examples-only

update-golden-sourcemap-candidates: ## Regenerate golden UPLC/map candidates without accepting them
	@./scripts/update_all_sourcemaps.sh --goldens-only

audit-golden-sourcemap-candidates: ## Prove candidate maps preserve provenance and fit exact pretty UPLC
	@python3 scripts/check_golden_sourcemap_candidates.py --require-changes

update-golden-sourcemaps: ## Update all sourcemaps after generator fixes
	@echo "Updating all sourcemaps with fixed generator..."
	@./scripts/update_all_sourcemaps.sh

# ─── pluc integration targets ───────────────────────────────────────────────

# pluc is included in the devShell via flake.nix.
# Override with PLUC env var if needed.
PLUC ?= $(shell command -v pluc 2>/dev/null)

test-pluc-parse: ## Validate all golden UPLC files with pluc --parse-only
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@echo "Validating golden UPLC files with pluc..."
	@pass=0; fail=0; \
	for f in test/golden/*.uplc; do \
		if $(PLUC) --parse-only "$$f" >/dev/null 2>&1; then \
			echo "  ✓ $$f"; \
			pass=$$((pass + 1)); \
		else \
			echo "  ✗ $$f"; \
			$(PLUC) --parse-only "$$f" 2>&1 | head -5; \
			fail=$$((fail + 1)); \
		fi; \
	done; \
	echo ""; \
	echo "Results: $$pass passed, $$fail failed"; \
	if [ $$fail -gt 0 ]; then exit 1; fi

test-pluc-eval: ## Evaluate golden UPLC files with pluc (parse + eval smoke test)
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@echo "Evaluating contracts with pluc..."
	@echo "(Note: validators are lambdas — full evaluation needs ScriptContext args)"
	@pass=0; fail=0; \
	for f in test/golden/*.uplc; do \
		echo -n "  $$f: "; \
		if $(PLUC) "$$f" >/dev/null 2>&1; then \
			echo "eval ✓"; \
			pass=$$((pass + 1)); \
		else \
			echo "eval ✗"; \
			fail=$$((fail + 1)); \
		fi; \
	done; \
	echo ""; \
	echo "Results: $$pass passed, $$fail failed"; \
	if [ $$fail -gt 0 ]; then exit 1; fi

test-pluc-costs: ## 📊 Measure UPLC execution costs with mock ScriptContext
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@echo "Measuring UPLC execution costs via pluc..."
	@echo ""
	@echo "Lambda evaluation costs (no ScriptContext applied):"
	@for f in test/golden/always_accept.uplc test/golden/vesting.uplc test/golden/minimal.uplc; do \
		costs=$$($(PLUC) --costs-stdout "$$f" 2>/dev/null | grep -oE 'cpu: [0-9]+ \| mem: [0-9]+' || echo "N/A"); \
		printf "  %-40s %s\n" "$$(basename $$f)" "$$costs"; \
	done
	@echo ""
	@echo "Full evaluation costs (with mock ScriptContext):"
	@TXINFO="Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], B #01], Constr 0 [Constr 2 [], B #01]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"; \
	CTX="(con data (Constr 0 [$$TXINFO, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I 42]]]]))"; \
	for contract in always_accept test_simple_accept minimal vesting test_goto_def time_validation_test; do \
		f="test/golden/$$contract.uplc"; \
		if [ -f "$$f" ]; then \
			costs=$$($(PLUC) --costs-stdout "$$f" --arg "$$CTX" 2>/dev/null | grep -oE 'cpu: [0-9]+ \| mem: [0-9]+' || echo "error/timeout"); \
			printf "  %-40s %s\n" "$$contract" "$$costs"; \
		fi; \
	done

test-pluc-integration: ## End-to-end pluc evaluation with mock ScriptContext
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@./scripts/test_pluc_integration.sh

test-o3-correctness: ## Verify O3 optimizations preserve accept/reject behavior
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@./scripts/test_o3_correctness.sh

test-opt-differential: ## O1-vs-O3 accept/reject differential over the shared pluc fixtures (LO=0 for O0); AUDIT-M3
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@./scripts/test_opt_differential.sh

test-blueprints: ## Generate + parse-validate CIP-57 blueprints for every contract
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@./scripts/test_blueprints.sh

test-cip171: ## Generate + validate CIP-0171 source-verification manifest
	@./scripts/test_cip171.sh

test-blaster: ## Generate Blaster projects and prove the smoke theorem when lake is available
	@dune build src/cabol.exe
	@./scripts/test_blaster.sh

test-blaster-generator-identity: ## Pin every emitted byte for the 24-case Blaster corpus
	@dune build src/cabol.exe
	@python3 ./scripts/test_blaster_generator_identity.py

verify-site: _build/default/src/wasm/cabol_browser_worker.bc.js ## Build the browser WASM bundle if needed, then verify the site
	python3 scripts/verify_site.py

_build/default/src/wasm/cabol_browser_worker.bc.js:
	nix develop .#wasm -c dune build --profile=browser -j 1 src/wasm/cabol_browser_worker.bc.js

.PHONY: test-blaster-safety-decoders test-blaster-fixed-vesting
test-blaster-safety-decoders: ## Check safety decoders in Lean without contract witness imports (requires prepared vendor deps)
	@cd test/blaster_safety && ../../scripts/run_lake_timeout.sh 900 -- $${LAKE:-lake} build CabolBlasterSafety.DecoderChecks

test-blaster-fixed-vesting: ## Check repaired vesting boundaries in pluc and Eval_reference (no universal proof claim)
	@timeout 600 dune build -j 1 src/cabol.exe
	@timeout 300 python3 scripts/check_blaster_fixed_vesting.py

test-blaster-strict: ## Generate Blaster projects and require Lake, using nix develop if needed
	@dune build src/cabol.exe
	@REQUIRE_LAKE=1 ./scripts/test_blaster.sh

test-blaster-nix: ## Prove Blaster theorems reusing nix-built Lean deps and proof tools
	@dune build src/cabol.exe
	@DEPS=$$(nix build .#blaster-lean-deps --no-link --print-out-paths) ; \
	 TOOLS=$$(nix build .#blaster-proof-tools --no-link --print-out-paths) ; \
	 echo "nix Lean deps  : $$DEPS" ; echo "nix proof tools: $$TOOLS" ; \
	 PATH="$$TOOLS/bin:$$PATH" BLASTER_NIX_DEPS="$$DEPS" BLASTER_NIX_PROOF_TOOLS="$$TOOLS" LAKE="$$TOOLS/bin/lake" REQUIRE_LAKE=1 ./scripts/test_blaster.sh

test-blaster-smoke-strict: ## Prove the generated Blaster smoke theorem, using nix develop if needed
	@dune build src/cabol.exe
	@./scripts/test_blaster_smoke_strict.sh

test-blaster-smoke-strict-nix: ## Prove strict Blaster smoke selectors reusing nix-built Lean deps and proof tools
	@dune build src/cabol.exe
	@DEPS=$$(nix build .#blaster-lean-deps --no-link --print-out-paths) ; \
	 TOOLS=$$(nix build .#blaster-proof-tools --no-link --print-out-paths) ; \
	 echo "nix Lean deps  : $$DEPS" ; echo "nix proof tools: $$TOOLS" ; \
	 PATH="$$TOOLS/bin:$$PATH" BLASTER_NIX_DEPS="$$DEPS" BLASTER_NIX_PROOF_TOOLS="$$TOOLS" LAKE="$$TOOLS/bin/lake" ./scripts/test_blaster_smoke_strict.sh

test-blaster-smoke-datum-spine: ## Prove the datum-spine strict smoke cases (lane 81 regression; ~4 min exclusive)
	@dune build src/cabol.exe
	@BLASTER_SMOKE_CASES="list-data-function,constr-data-function,list-accessor-function" ./scripts/test_blaster_smoke_strict.sh

test-blaster-smoke-datum-spine-nix: ## Prove the datum-spine cases reusing nix-built Lean deps and proof tools
	@dune build src/cabol.exe
	@DEPS=$$(nix build .#blaster-lean-deps --no-link --print-out-paths) ; \
	 TOOLS=$$(nix build .#blaster-proof-tools --no-link --print-out-paths) ; \
	 echo "nix Lean deps  : $$DEPS" ; echo "nix proof tools: $$TOOLS" ; \
	 PATH="$$TOOLS/bin:$$PATH" BLASTER_NIX_DEPS="$$DEPS" BLASTER_NIX_PROOF_TOOLS="$$TOOLS" LAKE="$$TOOLS/bin/lake" BLASTER_SMOKE_CASES="list-data-function,constr-data-function,list-accessor-function" ./scripts/test_blaster_smoke_strict.sh

test-blaster-ctf-strict: ## Prove Cardano CTF CABOL defect theorems; set BLASTER_CTF_CASES for focused runs
	@dune build src/cabol.exe
	@./scripts/test_blaster_ctf_strict.sh

test-blaster-ctf-nix: ## Prove CTF defect theorems reusing nix-built Lean deps and proof tools
	@dune build src/cabol.exe
	@DEPS=$$(nix build .#blaster-lean-deps --no-link --print-out-paths) ; \
	 TOOLS=$$(nix build .#blaster-proof-tools --no-link --print-out-paths) ; \
	 echo "nix Lean deps  : $$DEPS" ; echo "nix proof tools: $$TOOLS" ; \
	 PATH="$$TOOLS/bin:$$PATH" BLASTER_NIX_DEPS="$$DEPS" BLASTER_NIX_PROOF_TOOLS="$$TOOLS" LAKE="$$TOOLS/bin/lake" ./scripts/test_blaster_ctf_strict.sh

test-blaster-ctf-prep-cek-nix: ## Prove CTF cases with local Blaster CEK/proof fast paths
	@BLASTER_LAKE_REUSE=0 \
	 BLASTER_LAKE_PREP_CEK=1 \
	 BLASTER_LAKE_TIMEOUT_SECONDS=$${BLASTER_LAKE_TIMEOUT_SECONDS:-1200} \
	 $(MAKE) test-blaster-ctf-nix

test-blaster-ctf-prep-cek-legacy-list-nix: ## Prove CTF cases with legacy DataList CEK prep plus local proof fast paths
	@BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1 \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

.PHONY: test-blaster-prep-cek-qualification-unit test-blaster-prep-cek-semantics-nix test-blaster-prep-cek-mutation-nix test-blaster-prep-cek-census test-blaster-ctf-prep-cek-matrix-unit test-blaster-ctf-prep-cek-matrix-nix

test-blaster-prep-cek-qualification-unit: ## Check prepared-CEK gate sealing without running Lake
	@./scripts/test_blaster_prep_cek_structure.sh
	@./scripts/test_blaster_prep_cek_legacy_profile_unit.sh
	@./scripts/test_blaster_prep_cek_census_unit.sh
	@./scripts/test_blaster_prep_cek_mutation_unit.sh

.PHONY: test-blaster-pv11-nix
test-blaster-pv11-nix: ## Compare PV11 Flat Value decoding and execution in Lean and pluc
	@set -eu; deps=$$(timeout 3600 nix build .#blaster-lean-deps --no-link --print-out-paths); \
	 tools=$$(timeout 600 nix build .#blaster-proof-tools --no-link --print-out-paths); \
	 ws=$$(mktemp -d); trap 'rm -rf "$$ws"' EXIT; \
	 cp -R "$$deps/." "$$ws"; chmod -R u+w "$$ws"; \
	 PATH="$$tools/bin:$$PATH" python3 scripts/test_blaster_pv11.py "$$ws"

test-blaster-prep-cek-semantics-nix: ## Compare specialized CEK preparation with the pinned upstream CEK
	@./scripts/run_lake_timeout.sh 6000 -- ./scripts/run_blaster_prep_cek_gate.sh semantics

test-blaster-prep-cek-mutation-nix: ## Require all 13 prepared-CEK semantic mutant families to fail
	@./scripts/run_lake_timeout.sh 7200 -- ./scripts/run_blaster_prep_cek_gate.sh mutation

test-blaster-prep-cek-census: ## Check exact generated CTF builtins and UPLC term forms without Lake
	@./scripts/run_lake_timeout.sh 600 -- ./scripts/run_blaster_prep_cek_gate.sh census

test-blaster-ctf-prep-cek-matrix-unit: ## Check all 24 prepared-CEK profiles and caps without running Lake
	@./scripts/test_blaster_ctf_prep_cek_matrix_unit.sh

test-blaster-ctf-prep-cek-matrix-nix: ## Run the exact bounded 24-case prepared-CEK product matrix
	@./scripts/run_lake_timeout.sh 43200 -- ./scripts/run_blaster_prep_cek_gate.sh product-matrix

test-blaster-ctf-01-nix: ## Prove CTF-01 with local Blaster CEK/proof fast paths
	@BLASTER_CTF_CASES=ctf-01-sell-nft \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-ctf-02-nix: ## Prove CTF-02 with local Blaster CEK/proof fast paths
	@BLASTER_CTF_CASES=ctf-02-vesting \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-ctf-03-nix: ## Prove CTF-03 with local Blaster CEK/proof fast paths
	@BLASTER_CTF_CASES=ctf-03-multisig-treasury \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-ctf-04-nix: ## Prove CTF-04 with local Blaster CEK/proof fast paths
	@BLASTER_CTF_CASES=ctf-04-tipjar \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-ctf-05-nix: ## Prove CTF-05 with local Blaster CEK/proof fast paths
	@BLASTER_CTF_CASES=ctf-05-purchase-offer \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-ctf-06-nix: ## Prove CTF-06 with legacy DataList CEK prep plus local proof fast paths
	@BLASTER_CTF_CASES=ctf-06-tipjar-v2 \
	 $(MAKE) test-blaster-ctf-prep-cek-legacy-list-nix

test-blaster-ctf-07-nix: ## Prove CTF-07 with legacy DataList CEK prep (measured ~3600s Theorems)
	@BLASTER_CTF_CASES=ctf-07-multisig-treasury-v2 \
	 BLASTER_LAKE_TIMEOUT_SECONDS=$${BLASTER_LAKE_TIMEOUT_SECONDS:-3600} \
	 $(MAKE) test-blaster-ctf-prep-cek-legacy-list-nix

test-blaster-ctf-08-nix: ## Prove CTF-08 with local Blaster CEK/proof fast paths
	@BLASTER_CTF_CASES=ctf-08-lending \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-ctf-09-nix: ## Prove CTF-09 with legacy DataList CEK prep plus local proof fast paths
	@BLASTER_CTF_CASES=ctf-09-multisig-treasury-v3 \
	 $(MAKE) test-blaster-ctf-prep-cek-legacy-list-nix

test-blaster-ctf-10-nix: ## Prove CTF-10 with local Blaster CEK/proof fast paths
	@BLASTER_CTF_CASES=ctf-10-king-of-cardano \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-00-nix: ## Run bank-00 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-00-core-invariant \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-01-nix: ## Run bank-01 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-01-deposit \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-02-nix: ## Run bank-02 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-02-mutual-exclusion \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-03-nix: ## Run bank-03 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-03-increase-balance \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-04-nix: ## Run bank-04 focused Blaster proof gate (DataList legacy case-state + prep-CEK)
	@BLASTER_CTF_CASES=bank-04-lifecycle \
	 BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1 \
	 BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY=1 \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-05-nix: ## Run bank-05 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-05-misconfiguration \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-06-nix: ## Run bank-06 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-06-free-mint \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-07-nix: ## Run bank-07 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-07-no-mint-no-problem \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-08-nix: ## Run bank-08 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-08-self-collision \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-09-nix: ## Run bank-09 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-09-twin-bank \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-10-nix: ## Run bank-10 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-10-transfer \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-11-nix: ## Run bank-11 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-11-cheques \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-12-nix: ## Run bank-12 focused Blaster proof gate with local CEK/proof fast paths
	@BLASTER_CTF_CASES=bank-12-free-pass \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-bank-13-nix: ## Run bank-13 focused Blaster proof gate (measured ~2700s Theorems; 3600s lake cap)
	@BLASTER_CTF_CASES=bank-13-almost-there \
	 BLASTER_LAKE_TIMEOUT_SECONDS=$${BLASTER_LAKE_TIMEOUT_SECONDS:-3600} \
	 $(MAKE) test-blaster-ctf-prep-cek-nix

test-blaster-ctf-obligations: ## Build CTF Blaster Spec/Obligations; set BLASTER_CTF_CASES/WORKDIR for focused runs
	@dune build src/cabol.exe
	@BLASTER_CTF_TARGETS=CabolBlaster.Spec,CabolBlaster.Obligations ./scripts/test_blaster_ctf_strict.sh

test-blaster-ctf-obligations-nix: ## Build CTF Spec/Obligations reusing nix-built Lean deps and proof tools
	@dune build src/cabol.exe
	@DEPS=$$(nix build .#blaster-lean-deps --no-link --print-out-paths) ; \
	 TOOLS=$$(nix build .#blaster-proof-tools --no-link --print-out-paths) ; \
	 echo "nix Lean deps  : $$DEPS" ; echo "nix proof tools: $$TOOLS" ; \
	 BLASTER_CTF_TARGETS=CabolBlaster.Spec,CabolBlaster.Obligations \
	 PATH="$$TOOLS/bin:$$PATH" BLASTER_NIX_DEPS="$$DEPS" BLASTER_NIX_PROOF_TOOLS="$$TOOLS" LAKE="$$TOOLS/bin/lake" ./scripts/test_blaster_ctf_strict.sh

test-blaster-ctf-optimize: ## Build CTF Blaster only-optimize diagnostics; set BLASTER_CTF_CASES/WORKDIR for focused runs
	@dune build src/cabol.exe
	@BLASTER_CTF_TARGETS=CabolBlaster.Optimize ./scripts/test_blaster_ctf_strict.sh

test-blaster-ctf-optimize-nix: ## Build CTF only-optimize diagnostics reusing nix-built Lean deps and proof tools
	@dune build src/cabol.exe
	@DEPS=$$(nix build .#blaster-lean-deps --no-link --print-out-paths) ; \
	 TOOLS=$$(nix build .#blaster-proof-tools --no-link --print-out-paths) ; \
	 echo "nix Lean deps  : $$DEPS" ; echo "nix proof tools: $$TOOLS" ; \
	 BLASTER_CTF_TARGETS=CabolBlaster.Optimize \
	 PATH="$$TOOLS/bin:$$PATH" BLASTER_NIX_DEPS="$$DEPS" BLASTER_NIX_PROOF_TOOLS="$$TOOLS" LAKE="$$TOOLS/bin/lake" ./scripts/test_blaster_ctf_strict.sh

test-blaster-ctf-driver: ## Validate Cardano CTF strict driver controls without Lake
	@./scripts/test_blaster_ctf_strict_driver.sh

test-blaster-manifest-runner: ## Validate manifest-driven Blaster Lake target runner
	@./scripts/test_blaster_manifest_runner.sh

test-blaster-workspace-lock: ## Verify shared Blaster lock recovery and signal cleanup
	@./scripts/test_blaster_workspace_lock.sh

test-blaster-prep-cek-patch: ## Validate specialized CEK trampoline patch structure
	@./scripts/test_blaster_prep_cek_patch.sh

test-blaster-residual-eq-lemmas: ## Guard residual equation lemmas against missing CEK definitions
	@python3 ./scripts/test_blaster_residual_eq_lemmas.py

test-blaster-bank09-congruence-probe: ## Guard the bounded bank-09 observation-congruence experiment
	@./scripts/test_blaster_bank09_congruence_probe.sh

probe-blaster-bank09-congruence: ## Run bank-09 3x2 observation-congruence under a hard Lake cap
	@dune build src/cabol.exe
	@./scripts/probe_blaster_bank09_congruence.sh

test-blaster-product-integrity-structural: ## Always-on product integrity (axiom allowlist, root-gate unit, heartbeats)
	@./scripts/test_blaster_product_integrity_structural.sh

test-blaster-product-optimize: ## Product Optimize landings NC (budget/abort, root cache, opaque/false)
	@./scripts/test_blaster_product_optimize.sh

test-blaster-residual-bridges: ## Residual Data↔structure bridges + coverage fail-loud
	@./scripts/test_blaster_residual_bridges.sh

test-blaster-product-path-demo: ## Product path demo: prop_spec + exact closer + opaque NC
	@./scripts/test_blaster_product_path_demo.sh

test-blaster-print-axioms: ## TCB: structural allowlist + optional Lake #print axioms
	@./scripts/check_blaster_print_axioms.sh

test-blaster-resmoke-baseline: ## Product re-smoke: productize + typecheck + stale-upgrade (theorems opt-in)
	@./scripts/resmoke_blaster_product_baseline.sh

blaster-status: ## Regenerate machine-derived lode/BLASTER_STATUS.{json,md}
	@python3 ./scripts/blaster_status.py --write

test-blaster-status: ## Status registry + anti-fake-close + vacuity + drift
	@$(MAKE) --no-print-directory test-blaster-evidence-freshness
	@./scripts/test_blaster_status.sh

.PHONY: test-blaster-evidence-freshness
test-blaster-evidence-freshness: ## Verify proof-log provenance sealing and stale-source rejection
	@timeout 120 python3 ./scripts/test_blaster_evidence_freshness.py

# ─── Blaster fast aggregate (WO-B-FAST, interfaces-freeze v1.1 §7) ──────────
#
# The matrix driver checks for the local compiler even when its test
# driver only records the environment. Build it alongside the theorem
# suite so the matrix and generator identity gates work on a fresh clone.
# No Lake proof is run here. Tests that realize the pinned proof tools
# belong to test-blaster-fast-integration.
.PHONY: test-blaster-fast
test-blaster-fast: ## Check Blaster generation, portable evidence and structural gates without Lake
	@echo "== blaster-fast: local compiler and OCaml generator suite =="
	timeout 2400 nix develop -c bash -ec 'dune build -j 1 src/cabol.exe && dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential'
	@echo "== blaster-fast: status drift/vacuity/anti-fake-close + self-test (hermetic script) =="
	@timeout 300 ./scripts/test_blaster_status.sh
	@echo "== blaster-fast: status v3/UL-v2 classification unit =="
	@timeout 300 python3 scripts/test_blaster_status_v3_unit.py
	@echo "== blaster-fast: provenance v2 unit =="
	@timeout 300 python3 scripts/test_blaster_provenance_v2_unit.py
	@echo "== blaster-fast: axiom policy unit + policy-driven structural checker =="
	@timeout 300 bash scripts/test_blaster_axiom_policy_unit.sh
	@$(MAKE) --no-print-directory test-blaster-axiom-allowlist
	@echo "== blaster-fast: selector strictness (B-SEL) =="
	@$(MAKE) --no-print-directory test-blaster-ctf-driver
	@echo "== blaster-fast: manifest validator =="
	@$(MAKE) --no-print-directory test-blaster-manifest-validator
	@echo "== blaster-fast: manifest runner =="
	@$(MAKE) --no-print-directory test-blaster-manifest-runner
	@echo "== blaster-fast: workspace lock =="
	@$(MAKE) --no-print-directory test-blaster-workspace-lock
	@echo "== blaster-fast: prep-CEK qualification unit (B-ENV) =="
	@$(MAKE) --no-print-directory test-blaster-prep-cek-qualification-unit
	@echo "== blaster-fast: prep-CEK matrix unit (B-ENV) =="
	@$(MAKE) --no-print-directory test-blaster-ctf-prep-cek-matrix-unit
	@echo "== blaster-fast: structural integrity incl. heartbeat + pin subcheck (B-HB) =="
	@$(MAKE) --no-print-directory test-blaster-product-integrity-structural
	@echo "== blaster-fast: direct-matrix caps unit (B-CAP) =="
	@timeout 300 bash scripts/test_blaster_direct_matrix_caps.sh
	@echo "== blaster-fast: generator-identity unit, tree/diff logic =="
	@timeout 300 python3 scripts/test_blaster_generator_identity_unit.py
	@echo "== blaster-fast: generator identity (24 generated projects) =="
	@timeout 2400 nix develop -c python3 scripts/test_blaster_generator_identity.py
	@echo "== blaster-fast: pin fidelity =="
	@$(MAKE) --no-print-directory test-blaster-pin-fidelity
	@echo "== blaster-fast: residual structural checks =="
	@$(MAKE) --no-print-directory test-blaster-residual-eq-lemmas

# Nix-requiring half of the fast gate. Realizes `.#blaster-proof-tools` once —
# the nix build itself is bounded by the caller (e.g. `timeout 3600 make …`).
# Contains exactly the checks that need realized Nix outputs (today: the
# pinned-proof-tools resolution exercised by evidence freshness).
.PHONY: test-blaster-fast-integration
test-blaster-fast-integration: ## Nix-requiring Blaster checks; realizes .#blaster-proof-tools once (caller bounds the build)
	@echo "== blaster-fast-integration: realizing .#blaster-proof-tools once (bounded by the caller) =="
	@tools=$$(nix build .#blaster-proof-tools --no-link --print-out-paths 2>&1) \
	  || { echo "test-blaster-fast-integration: missing prerequisite derivation .#blaster-proof-tools" >&2; \
	       echo "  realize it first, bounded by the caller, then re-run this target:" >&2; \
	       echo "    nix build .#blaster-proof-tools --no-link" >&2; \
	       printf '  nix said: %s\n' "$$tools" >&2; \
	       exit 1; }; \
	echo "== blaster-fast-integration: nix proof tools realized =="; \
	echo "$$tools"
	@$(MAKE) --no-print-directory test-blaster-evidence-freshness
	@echo "== blaster-fast-integration: official nix tool identity + Make wiring =="
	@timeout 300 python3 ./scripts/test_blaster_evidence_freshness_nix.py

test-blaster-universal-lift-rebuild: ## Durable UniversalLift rebuild for residual banks (U1); pass BANKS="01 04" for subset
	@dune build src/cabol.exe
	@bash ./scripts/rebuild_blaster_universal_lift.sh $(BANKS)

test-blaster-universal-lift-rebuild-nix: ## U1 rebuild reusing nix-built Lean deps + proof tools (no network)
	@dune build src/cabol.exe
	@DEPS=$$(nix build .#blaster-lean-deps --no-link --print-out-paths) ; \
	 TOOLS=$$(nix build .#blaster-proof-tools --no-link --print-out-paths) ; \
	 echo "nix Lean deps  : $$DEPS" ; echo "nix proof tools: $$TOOLS" ; \
	 CABOL_BLASTER_LEAN_DEPS="$$DEPS" CABOL_BLASTER_PROOF_TOOLS="$$TOOLS" \
	 bash ./scripts/rebuild_blaster_universal_lift.sh $(BANKS)

# Ad-hoc lake/lean in a workdir with hard wall-clock kill (never unbounded Theorems thrash).
# Usage: make lake-timeout WD=path/to/foo.blaster TARGET=CabolBlaster.Theorems SECS=900
#    or: make lake-timeout WD=… CMD='lake env lean CabolBlaster/Foo.lean' SECS=600
SECS ?= 900
TARGET ?= CabolBlaster.Theorems
CMD ?=
lake-timeout: ## Wall-clock lake build in WD (default TARGET=Theorems, SECS=900)
	@if [ -z "$(WD)" ]; then echo "usage: make lake-timeout WD=<blaster-workdir> [TARGET=…] [SECS=900]" >&2; exit 2; fi
	@if [ ! -d "$(WD)" ]; then echo "FAIL: WD not a directory: $(WD)" >&2; exit 1; fi
	@if [ -n "$(CMD)" ]; then \
	  ( cd "$(WD)" && $(CURDIR)/scripts/run_lake_timeout.sh $(SECS) -- $(CMD) ); \
	else \
	  ( cd "$(WD)" && $(CURDIR)/scripts/run_lake_timeout.sh $(SECS) -- lake build $(TARGET) ); \
	fi

test-run-lake-timeout: ## Self-test run_lake_timeout.sh (timeout + success paths)
	@./scripts/test_run_lake_timeout.sh

test-blaster-pin-fidelity: ## Structural pin-field ledger for residual deep-pins
	@python3 ./scripts/blaster_pin_fidelity.py --write --check

test-blaster-direct-matrix-nix: ## Revalidate 17 direct fixtures; write evidence receipts
	@./scripts/test_blaster_direct_matrix.sh

test-blaster-axiom-allowlist: ## Fail if deep-pin/product finals use blaster/sorry/axiom closers
	@python3 ./scripts/check_blaster_axiom_allowlist.py --self-test
	@python3 ./scripts/check_blaster_axiom_allowlist.py

test-blaster-manifest-validator: ## Validate Blaster manifest theorem metadata schema checks
	@./scripts/test_blaster_manifest_validator.sh

audit-cardano-ctf: ## Audit local CTF CABOL defect transcriptions; set CARDANO_CTF_DIR for upstream comparison
	@dune build src/cabol.exe
	@./scripts/audit_cardano_ctf_corpus.sh

audit-cardano-ctf-upstream: ## Fetch Invariant-0/cardano-ctf and audit local CABOL CTF transcriptions against it
	@./scripts/audit_cardano_ctf_upstream.sh

compare-ctf06-aiken: ## Compare CABOL CTF-06 UPLC metrics against upstream Aiken
	@./scripts/compare_ctf06_aiken.sh

test-compare-ctf06-aiken: ## Validate the CTF-06 CABOL/Aiken comparison helper
	@./scripts/test_compare_ctf06_aiken.sh

test-lsp: ## Run the focused LSP regression tests
	@echo "Running LSP regression tests..."
	@dune build @test/lsp/runtest --force

bench: ## 📊 Run pluc integration scenarios + print a cost table (with baseline diff)
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@./scripts/bench.sh

bench-save: ## Re-record the baseline from current runs (bench/baseline.txt)
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@./scripts/bench.sh --save

bench-check: ## Fail if any scenario regressed > BENCH_THRESHOLD_PCT (default 5%)
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@./scripts/bench.sh --check

bench-opt-levels: ## Compare representative pluc costs at O0/O1/O3
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@./scripts/bench_opt_levels.sh

bench-opt-levels-save: ## Save representative O0/O1/O3 cost baseline
	@if [ -z "$(PLUC)" ]; then echo "⚠  pluc not found — enter nix develop shell first"; exit 1; fi
	@./scripts/bench_opt_levels.sh --save

# ─── Cross-language equivalence targets ────────────────────────────────

compile-aiken-refs: ## Compile Aiken reference contracts to textual UPLC
	@./scripts/compile_aiken_references.sh

# Only differential tests need an archived compiler. Never dispatch to
# this executable from a product command.
ifndef CABOL_LEGACY_CLI
CABOL_LEGACY_CLI := $(CURDIR)/_build/reference/cabol-9865d8420
$(CABOL_LEGACY_CLI): scripts/test/build_cabol_reference.sh
	@timeout 1300 scripts/test/build_cabol_reference.sh "$@"
endif
test-cabol-cir-features test-cabol-cir test-cabol-cir-parity: export CABOL_LEGACY_CLI := $(CABOL_LEGACY_CLI)

.PHONY: test-cabol-cir-features test-cabol-cir test-cabol-cir-parity
test-cabol-cir-features: $(CABOL_LEGACY_CLI) ## Exercise CABOL Cardano IR constructs through the CLI and pinned evaluator
	@timeout 900 dune build -j 1 src/cabol.exe
	@set -e; for feature in math prim exits control arrays tables inspect fixed inline sums geq bytes until data bls access optional blank calls refs controls basic deep round loop routes; do \
		echo "Checking Cardano IR $$feature"; \
		timeout 620 python3 -B "scripts/test/test_cir_$$feature.py"; \
	done
	@timeout 60 python3 -B scripts/test/test_cir_profile.py --self-test
	@timeout 420 python3 -B scripts/test/test_call_cir_budget.py

test-cabol-cir: export CABOL_CIR_ARCHIVE_JOBS ?= 4
test-cabol-cir: test-cabol-cir-features ## Check CABOL lowering, interval endpoints and V3 benchmark verdicts
	@timeout 900 dune build -j 1 src/cabol.exe test/equivalence/test_cabol_cir_diff.exe
	@OUNIT_RUNNER=sequential timeout 600 _build/default/test/equivalence/test_cabol_cir_diff.exe
	@timeout 180 python3 scripts/test/test_cabol_cir_runtime.py
	@timeout 150 python3 scripts/test/test_cabol_cir_batch.py
	@timeout 300 python3 -B scripts/test/test_cir_options.py --oracle "$(CABOL_LEGACY_CLI)"
	@timeout 60 python3 scripts/test/test_cabol_cir_parity.py --self-test
	@timeout 600 python3 scripts/test/test_cabol_cir_parity.py --section bench
	@timeout 420 python3 -B scripts/test/test_cir_profile.py --check-budget --no-attribute

test-cabol-cir-parity: test-cabol-cir ## Compare all CABOL contracts against the archived compiler and compare all registered batteries
	@timeout 2400 python3 -Bu scripts/test/test_cabol_cir_parity.py --section contracts --require-lowered
	@timeout 7200 python3 -Bu scripts/test/test_cabol_cir_parity.py --section corpus --require-lowered --require-batteries --max-cir-flat-bytes 16383 --jobs 3
	@timeout 6600 python3 -Bu scripts/test/test_cir_forestry.py

test-equivalence: ## Run property-based equivalence tests (CABOL vs Aiken)
	@echo "Running cross-language equivalence tests..."
	@dune exec test/equivalence/test_equivalence.exe

.PHONY: test-live-d123-composition test-live-d123-composition-focused test-live-d123-observation
test-live-d123-composition: ## Verify forty production routes through retained D1/D2/D3 artifacts
	@echo "Running live family D1/D2/D3 composition..."
	@timeout --kill-after=30s 1200 dune build -j 1 @install
	@timeout --kill-after=30s 1800 dune exec -j 1 test/family/test_live_d123_composition.exe -- -runner sequential $(D123_TEST_ARGS)

test-live-d123-observation: ## Verify evaluator process evidence retention without an archive build
	@timeout --kill-after=10s 120 dune exec -j 1 test/family/test_live_d123_composition.exe -- -runner sequential -only-test 'live-d123-composition:29:vector success retains exact process evidence' -only-test 'live-d123-composition:30:vector signal retains evidence without becoming rejection' -only-test 'live-d123-composition:31:vector missing program retains failure evidence'

# H1 host-evidence commands are file-independent and cannot be bypassed by a same-named file.
.PHONY: host-evidence-build test-host-evidence-syntax test-host-evidence-scope test-host-evidence-dune test-host-evidence-checker test-host-evidence-mutations host-evidence-generate host-evidence-verify test-host-evidence-reproducibility host-evidence-seal

# Both retained routes execute serial/serial, serial/eight and eight/eight pairs.
test-live-d123-composition-focused: ## Verify retained Karda FC00 and CardaLog FC04 R5
	@$(MAKE) test-live-d123-composition D123_TEST_ARGS='-only-test "live-d123-composition:12:r4 identity karda fc00" -only-test "live-d123-composition:13:r4 identity cardalog fc04"'

host-evidence-build: ## Build the standalone host-evidence tool (Milestone B)
	@timeout --kill-after=10s 180 dune build -j1 scripts/host_evidence/host_evidence_main.exe

test-host-evidence-syntax: host-evidence-build ## Run the Milestone A and B source-record contracts
	@timeout --kill-after=10s 120 python3 -B test/family/host_evidence/test_host_evidence.py
	@timeout --kill-after=10s 120 python3 -B test/family/host_evidence/test_host_evidence_b.py

test-host-evidence-scope: ## Run the host-evidence scope contract (implemented in Milestone C)
	@echo "host-evidence scope contract is intentionally unavailable before Milestone C" >&2; exit 2

test-host-evidence-dune: ## Run the host-evidence Dune contract (implemented in Milestone D)
	@echo "host-evidence Dune contract is intentionally unavailable before Milestone D" >&2; exit 2

test-host-evidence-checker: host-evidence-build ## Run the independent host-evidence checker
	@timeout --kill-after=10s 120 python3 -B test/family/host_evidence/test_host_evidence_b.py -k independent_checker

test-host-evidence-mutations: ## Run mutation checks (implemented in Milestone E)
	@echo "host-evidence mutations are intentionally unavailable before Milestone E" >&2; exit 2

host-evidence-generate: ## Generate a host-evidence certificate (implemented in Milestone F)
	@echo "host-evidence generation is intentionally unavailable before Milestone F" >&2; exit 2

host-evidence-verify: ## Verify a host-evidence certificate (implemented in Milestone E)
	@echo "host-evidence verification is intentionally unavailable before Milestone E" >&2; exit 2

test-host-evidence-reproducibility: ## Test sealed host-evidence reproduction (implemented in Milestone F)
	@echo "host-evidence reproducibility is intentionally unavailable before Milestone F" >&2; exit 2

host-evidence-seal: ## Seal host-evidence hashes (implemented in Milestone F)
	@echo "host-evidence sealing is intentionally unavailable before Milestone F" >&2; exit 2

##@ Lane dashboard
.PHONY: lanes test-lane-dashboard
LANES_PORT ?= 8766
LANES_CONFIG ?= lode/language-family/explicit-purpose-2026-10-12/lanes.json
# Directory of the loop logs named in the lanes file. Empty: no loop state.
LANES_LOG_DIR ?=

lanes: ## Open the live dashboard of the parallel lanes: progress and commit graph (Ctrl-C stops)
	@python3 -B scripts/lane_dashboard/lane_dashboard.py serve --config $(LANES_CONFIG) --port $(LANES_PORT) $(if $(LANES_LOG_DIR),--log-dir $(LANES_LOG_DIR),)

test-lane-dashboard: ## Test the lane dashboard (progress and loop-log readings, HTTP surface, page script)
	@timeout --kill-after=10s 120 python3 -B -m unittest -q scripts/test/lane_dashboard/test_lane_dashboard.py
	@if command -v node >/dev/null 2>&1; then \
	  timeout --kill-after=10s 60 node --test --test-reporter dot scripts/test/lane_dashboard/test_page.js; \
	else \
	  echo "node is not on PATH; running the page tests through nix run nixpkgs#nodejs"; \
	  timeout --kill-after=10s 600 nix run nixpkgs#nodejs -- --test --test-reporter dot scripts/test/lane_dashboard/test_page.js; \
	fi

##@ Contract review
.PHONY: review review-comments test-contract-review
REVIEW_PORT ?= 8765

review: ## Open the contract review page: comment on character ranges of any contract (Ctrl-C stops)
	@python3 -B scripts/contract_review/contract_review.py serve --port $(REVIEW_PORT)

review-comments: ## Print the open contract review comments with their current positions
	@python3 -B scripts/contract_review/contract_review.py list

test-contract-review: ## Test the contract review tool (anchors, revisions, threads, HTTP API, CLI, highlighter)
	@timeout --kill-after=10s 240 python3 -B -m unittest -q scripts/test/contract_review/test_contract_review.py
	@if command -v node >/dev/null 2>&1; then \
	  timeout --kill-after=10s 60 node --test --test-reporter dot scripts/test/contract_review/test_highlight.js; \
	else \
	  echo "node is not on PATH; running the highlighter tests through nix run nixpkgs#nodejs"; \
	  timeout --kill-after=10s 600 nix run nixpkgs#nodejs -- --test --test-reporter dot scripts/test/contract_review/test_highlight.js; \
	fi

.PHONY: test-r4p1l-params-golden update-r4p1l-params-golden
# R4-P1 lane L: cardalog CLG-28 parameter spelling — determinism goldens
# (applied instance byte golden; test/golden/params/).
test-r4p1l-params-golden: ## Run the R4-P1 cardalog params suite against the committed goldens
	@echo "Checking R4-P1 cardalog applied-instance goldens..."
	@DUNE_CACHE=enabled direnv exec . dune build -j 1 test/cardalog/test_r4p1_params.exe
	@CABOL_R4P1L_GOLDEN_DIR=$(CURDIR)/test/golden/params \
		DUNE_CACHE=enabled direnv exec . dune exec -- ./test/cardalog/test_r4p1_params.exe

update-r4p1l-params-golden: ## Regenerate the R4-P1 cardalog applied-instance golden bytes
	@echo "Regenerating R4-P1 cardalog applied-instance goldens..."
	@DUNE_CACHE=enabled direnv exec . dune build -j 1 test/cardalog/test_r4p1_params.exe
	@CABOL_R4P1L_GOLDEN_UPDATE=1 CABOL_R4P1L_GOLDEN_DIR=$(CURDIR)/test/golden/params \
		DUNE_CACHE=enabled direnv exec . dune exec -- ./test/cardalog/test_r4p1_params.exe

.PHONY: test-r4p0-params-golden update-r4p0-params-golden
# R4-P0: compile-time script-parameter application — determinism goldens
# (applied instance byte golden; test/golden/params/).
test-r4p0-params-golden: ## Run the R4-P0 params suite against the committed goldens
	@echo "Checking R4-P0 applied-instance goldens..."
	@DUNE_CACHE=enabled direnv exec . dune build -j 1 test/backend/test_apply_params.exe
	@CABOL_R4P0_GOLDEN_DIR=$(CURDIR)/test/golden/params \
		DUNE_CACHE=enabled direnv exec . dune exec -- ./test/backend/test_apply_params.exe

update-r4p0-params-golden: ## Regenerate the R4-P0 applied-instance golden bytes
	@echo "Regenerating R4-P0 applied-instance goldens..."
	@DUNE_CACHE=enabled direnv exec . dune build -j 1 test/backend/test_apply_params.exe
	@CABOL_R4P0_GOLDEN_UPDATE=1 CABOL_R4P0_GOLDEN_DIR=$(CURDIR)/test/golden/params \
		DUNE_CACHE=enabled direnv exec . dune exec -- ./test/backend/test_apply_params.exe

.PHONY: test-cost-unit
test-cost-unit: ## Run the cost harness unit tests (fake compiler and evaluator, plus pluc on PATH)
	@python3 -m unittest discover -s scripts/test/cost

.PHONY: test-cost-fixture-matrix
# Ruling 5 (2026-10-14): the five locked vesting fixtures share one verdict
# matrix (48 accept / 70 reject under the fixed evaluator). Part of
# `make test` since strictness round 2 landed. Under D2 (user decision
# 2026-11-05) a default-level reject may arrive as an evaluator fault
# instead of the named check, per frontend, so the locked-equality
# comparison uses the D2 profile: same verdict required, a reject row
# whose kind moves between check and evaluator is reported, not a
# difference; accept<->reject still fails; rows compiled below O3 stay
# strict. The EXIT trap deletes the temporary directory on success and on failure,
# then exits with the status of the failing command.
test-cost-fixture-matrix: ## Check that the five locked vesting fixtures have one verdict matrix (reference PasCard)
	work=$$(mktemp -d) && \
	trap 'status=$$?; rm -rf "$$work"; exit $$status' EXIT && \
	python3 scripts/cost/guard.py matrix \
		--bindir _build/install/default/bin \
		--out "$$work/matrix.json" \
		--work "$$work/build" \
		--case locked-fc01-cabol \
		--case locked-fc01-pascard \
		--case locked-fc01-adabasic \
		--case locked-fc01-karda \
		--case locked-fc01-cardalog && \
	python3 scripts/cost/guard.py equal "$$work/matrix.json" \
		--case locked-fc01-cabol \
		--case locked-fc01-pascard \
		--case locked-fc01-adabasic \
		--case locked-fc01-karda \
		--case locked-fc01-cardalog \
		--reference locked-fc01-pascard \
		--profile d2

.PHONY: test-cost-rewarding-accept
# Ruling 13 (2026-10-14): one REWARDING accept per language, checked
# against the declared verdict of each context. Part of `make test`.
# The EXIT trap deletes the temporary directory on success
# and on failure, then exits with the status of the failing command.
test-cost-rewarding-accept: ## Check one REWARDING accept and its controls per language
	work=$$(mktemp -d) && \
	trap 'status=$$?; rm -rf "$$work"; exit $$status' EXIT && \
	python3 scripts/cost/guard.py matrix \
		--bindir _build/install/default/bin \
		--out "$$work/matrix.json" \
		--work "$$work/build" \
		--case rewarding-cabol \
		--case rewarding-pascard \
		--case rewarding-adabasic \
		--case rewarding-karda \
		--case rewarding-cardalog && \
	python3 scripts/cost/guard.py expect "$$work/matrix.json" \
		--case rewarding-cabol \
		--case rewarding-pascard \
		--case rewarding-adabasic \
		--case rewarding-karda \
		--case rewarding-cardalog

.PHONY: test-cost-unchecked-user-matrix
# Guard-flags F10: the user-Data rows of the five locked vesting fixtures
# share one verdict with all classes off and with fault-guards alone.
# Ledger and purpose rows are not compared: those classes may change
# verdicts and kinds on their own subjects, and fault-guards may change
# a reject kind from check to evaluator fault. Under D2 (user decision
# 2026-11-05) a default-level reject may also arrive as an evaluator
# fault instead of the named check, per frontend, so both `equal` calls
# and the user-rows script use the D2 kind allowance (same verdict
# required, check<->evaluator reported/tolerated; accept<->reject still
# fails; rows compiled below O3 stay strict). Both matrices are built
# before any gating check, so a failing `equal` can never route the
# script at a matrix that was never written. The all-off `equal` gates;
# the fault-only `equal` is shown for the record (lawful ledger kind
# differences) and the user-rows script gates. Part of `make test`.
# The EXIT trap deletes the temporary directory on success and on
# failure, then exits with the status of the failing command.
test-cost-unchecked-user-matrix: ## Check unchecked user-Data rows match across the five fixtures
	work=$$(mktemp -d) && \
	trap 'status=$$?; rm -rf "$$work"; exit $$status' EXIT && \
	python3 scripts/cost/guard.py matrix \
		--bindir _build/install/default/bin \
		--out "$$work/all.json" \
		--work "$$work/all-build" \
		--case locked-fc01-cabol \
		--case locked-fc01-pascard \
		--case locked-fc01-adabasic \
		--case locked-fc01-karda \
		--case locked-fc01-cardalog \
		--compile-arg=--unchecked=ledger-context,fault-guards,purpose && \
	python3 scripts/cost/guard.py matrix \
		--bindir _build/install/default/bin \
		--out "$$work/fault.json" \
		--work "$$work/fault-build" \
		--case locked-fc01-cabol \
		--case locked-fc01-pascard \
		--case locked-fc01-adabasic \
		--case locked-fc01-karda \
		--case locked-fc01-cardalog \
		--compile-arg=--unchecked=fault-guards && \
	python3 scripts/cost/guard.py equal "$$work/all.json" \
		--case locked-fc01-cabol \
		--case locked-fc01-pascard \
		--case locked-fc01-adabasic \
		--case locked-fc01-karda \
		--case locked-fc01-cardalog \
		--reference locked-fc01-pascard \
		--profile unchecked,d2 && \
	python3 scripts/test/cost/check_unchecked_user_rows.py "$$work/all.json" \
		--reference locked-fc01-pascard \
		--case locked-fc01-cabol \
		--case locked-fc01-pascard \
		--case locked-fc01-adabasic \
		--case locked-fc01-karda \
		--case locked-fc01-cardalog && \
	python3 scripts/cost/guard.py equal "$$work/fault.json" \
		--case locked-fc01-cabol \
		--case locked-fc01-pascard \
		--case locked-fc01-adabasic \
		--case locked-fc01-karda \
		--case locked-fc01-cardalog \
		--reference locked-fc01-pascard \
		--profile unchecked,d2; \
	test $$? -le 1 && \
	python3 scripts/test/cost/check_unchecked_user_rows.py "$$work/fault.json" \
		--reference locked-fc01-pascard \
		--case locked-fc01-cabol \
		--case locked-fc01-pascard \
		--case locked-fc01-adabasic \
		--case locked-fc01-karda \
		--case locked-fc01-cardalog
