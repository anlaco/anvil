# Anvil — build orchestration.
#
# `anvil` is a binary that embeds the engine's WASM guest (ADR-0011), so the
# guest has to be built before the host, whose `build.rs` copies it and does
# not build it. This exists so that order does not have to be remembered.
#
# The WASM bridge is built here too, but it is no longer part of that chain:
# since ADR-0046 nothing places it next to `anvil` and nothing spawns it — it
# is an executor like any other, installed once with `make install-executors`.
#
#   make build     everything in debug
#   make release   everything in release  ← the binary that gets distributed
#   make test      tests of the core, the host and the two executor SDKs
#   make check     fmt + clippy for the four workspaces (what CI will demand)
#   make fmt       applies the format
#   make run       runs the basic example with the debug binary
#   make install-executors   installs the executors into ~/.anvil/executors
#   make clean     cleans the four targets
#
# The four workspaces are deliberately independent (the core does not drag in
# wasmtime, ADR-0011; the Rust step SDK links nothing of Anvil's, ADR-0024),
# hence the `--manifest-path` calls.
#
# These recipes are POSIX-portable and also run on Windows under Git Bash
# (ADR-0036), which `.github/workflows/ci.yml`'s `ci-windows` job exercises —
# no separate Windows recipes exist. The one platform difference they carry
# is `EXE`, below.

HOST    := packaging/anvil-host/Cargo.toml
BRIDGE  := executors/wasm/Cargo.toml
RUSTSDK := executors/rust/Cargo.toml
EXAMPLE := ejemplos/hola-paso/Cargo.toml
# The two-module department (`ejemplos/departamento`), what
# `demo_departamento.yseq` loads (ADR-0025).
DEPT    := ejemplos/departamento/Cargo.toml
GUESTS  := -p motor
TARGET  := wasm32-wasip2

# Windows names every executable with `.exe`; `OS` is `Windows_NT` there,
# Git Bash included, and unset elsewhere. Without it `dept` copied a bridge
# that does not exist under that name.
EXE := $(if $(filter Windows_NT,$(OS)),.exe,)

ANVIL_DEBUG   := packaging/anvil-host/target/debug/anvil$(EXE)
ANVIL_RELEASE := packaging/anvil-host/target/release/anvil$(EXE)

.PHONY: all build release test test-core test-bridge test-host test-executors \
        test-executors-rust test-executors-csharp example example-release dept check fmt run clean help \
        check-paridad paridad install-executors

all: build

## Builds guests + bridge + host in debug.
build: example
	cargo build --target $(TARGET) $(GUESTS)
	cargo build --manifest-path $(BRIDGE)
	cargo build --manifest-path $(HOST)
	@$(MAKE) --no-print-directory dept
	@echo "ready → $(ANVIL_DEBUG)"

## The reference step component (`ejemplos/hola-paso`), the one
## `demo_wasm.yseq` loads. It builds with the plain toolchain: the SDK carries
## the WIT and the bindings, so there is no `cargo component` to install
## (ADR-0024). Until the SDK existed nothing built it — not the Makefile and
## not CI — and it was a manual acceptance criterion.
example:
	cargo build --target $(TARGET) --manifest-path $(EXAMPLE)
	cargo build --target $(TARGET) --manifest-path $(DEPT)

## Same components, optimized. `release` assembles the department from these:
## wasmtime compiles every module on each run, and a debug module is ~40 times
## the size (5 MB against 126 KB for `demo`), which cost ~0.3 s per run.
example-release:
	cargo build --release --target $(TARGET) --manifest-path $(EXAMPLE)
	cargo build --release --target $(TARGET) --manifest-path $(DEPT)

## Assembles the example **department** (ADR-0027): the modules the demo bench
## serves. Since ADR-0046 it is modules and nothing else — the executor's
## binary is installed once, in `~/.anvil/executors/`, not copied into every
## project that wants steps served. `code: departamento/dist` in the examples'
## `dev:` block points here.
DIST := ejemplos/departamento/dist
WASM_PROFILE ?= debug
dept:
	@mkdir -p $(DIST)
	@cp ejemplos/departamento/target/$(TARGET)/$(WASM_PROFILE)/*.wasm $(DIST)/
	@cp ejemplos/hola-paso/target/$(TARGET)/$(WASM_PROFILE)/*.wasm $(DIST)/
	@echo "department ready → $(DIST)"

## Same, in release. The release binary starts in ~1 s; the debug one takes
## tens of seconds because wasmtime compiles the guests unoptimized.
release: example-release
	cargo build --release --target $(TARGET) $(GUESTS)
	cargo build --release --manifest-path $(BRIDGE)
	cargo build --release --manifest-path $(HOST)
	@$(MAKE) --no-print-directory dept WASM_PROFILE=release
	@echo "ready → $(ANVIL_RELEASE)"

test: test-core test-bridge test-host test-executors test-executors-rust \
      test-executors-csharp test-editor

## Tests of the core workspace (no network and no compiled guests needed).
test-core:
	cargo test

## Tests of the bridge (its own workspace, like the host, but with no build.rs
## that demands artifacts: they are unit tests, pure).
test-bridge:
	cargo test --manifest-path $(BRIDGE)

## Tests of the host (its own workspace). Its `build.rs` demands the artifacts,
## so we build first.
test-host: build
	cargo test --manifest-path $(HOST)

## Tests of the Rust step-authoring SDK (`anvil-step`). Native: what they test
## is the surface you write a step with, so none of them needs WASM — the same
## thing that lets a step's own unit tests call it directly. The department's
## modules are tested the same way: the `demo` bench is what every example and
## CI job measures against (ADR-0041), so its behaviour is asserted, not assumed.
test-executors-rust:
	cargo test --manifest-path $(RUSTSDK)
	cargo test --manifest-path $(DEPT)

## Tests of the Python step-executor SDK (`anvil_step`). stdlib only: they
## need neither `grpcio` nor the generated stubs, because what they test is
## the surface you write a step with, not the wire. Without python3, a warning
## is printed and we carry on: the core does not depend on it.
test-executors:
	@if command -v python3 >/dev/null 2>&1; then \
		cd executors/python && python3 -m unittest discover -p 'test_*.py'; \
	else \
		echo "no python3: Python executor tests skipped"; \
	fi

## Tests of the C# step-executor SDK (`Anvil.Step`) and its source generator.
## Without dotnet, a warning is printed and we carry on, like the Python and
## editor suites: the core does not depend on it.
test-executors-csharp:
	@if command -v dotnet >/dev/null 2>&1; then \
		DOTNET_NOLOGO=1 dotnet test executors/csharp/Anvil.Step.sln -v quiet; \
	else \
		echo "no dotnet: C# executor tests skipped"; \
	fi

## Tests of the editor: the engine guest run in a JavaScript host. Needs the
## release guest built (`make release`) and the transpiler output, which is
## build artifact and not committed — so it transpiles first. Without node, a
## warning is printed and we carry on, like the Python one: the core does not
## depend on it.
test-editor:
	@if command -v node >/dev/null 2>&1; then \
		if [ -f target/$(TARGET)/release/anvil-guest.wasm ]; then \
			cd editor && npm run --silent transpile && node --test 'test/*.test.mjs'; \
		else \
			echo "no release guest: editor tests skipped (run 'make release' first)"; \
		fi; \
	else \
		echo "no node: editor tests skipped"; \
	fi

## Format and lints of the three workspaces, exactly what CI will demand.
## No `rustfmt.toml`: the format is Rust's default official style. The lints
## are at zero, so `-D warnings` cuts: a new warning is a failure, not noise.
##
## It depends on `build` because clippy over the host **runs its `build.rs`**,
## and that one demands the guests and the bridge already built (`cargo fmt`
## does not: it runs no build scripts). Without this dependency, `make check`
## on a clean tree dies with `failed to run custom build command for anvil-host`.
check: build
	cargo fmt --check
	cargo fmt --check --manifest-path $(HOST)
	cargo fmt --check --manifest-path $(BRIDGE)
	cargo fmt --check --all --manifest-path $(RUSTSDK)
	cargo fmt --check --manifest-path $(EXAMPLE)
	cargo fmt --check --all --manifest-path $(DEPT)
	cargo clippy --all-targets -- -D warnings
	cargo clippy --manifest-path $(HOST) --all-targets -- -D warnings
	cargo clippy --manifest-path $(BRIDGE) --all-targets -- -D warnings
	cargo clippy --manifest-path $(RUSTSDK) --all-targets -- -D warnings
	cargo clippy --target $(TARGET) --manifest-path $(EXAMPLE) -- -D warnings
	cargo clippy --target $(TARGET) --manifest-path $(DEPT) -- -D warnings
	@if command -v dotnet >/dev/null 2>&1; then \
		DOTNET_NOLOGO=1 dotnet format executors/csharp/Anvil.Step.sln --verify-no-changes; \
	else \
		echo "no dotnet: C# format check skipped"; \
	fi
	@$(MAKE) --no-print-directory check-paridad

## The published parity page is generated from the editor's inventory
## (ADR-0043 §5), so it can go stale in exactly one way: someone edits
## `editor/src/paridad.mjs` and does not regenerate. This is what stops that
## reaching a release, where the page is what a TestStand user reads before
## deciding whether to try Anvil. Needs no build and no transpiler output —
## the inventory is plain data.
check-paridad:
	@if command -v node >/dev/null 2>&1; then \
		node editor/scripts/paridad-a-doc.mjs --check; \
	else \
		echo "no node: parity page check skipped"; \
	fi

## Regenerates the parity page (what `check-paridad` verifies).
paridad:
	node editor/scripts/paridad-a-doc.mjs

## Applies the format (what `check` verifies).
fmt:
	cargo fmt
	cargo fmt --manifest-path $(HOST)
	cargo fmt --manifest-path $(BRIDGE)
	cargo fmt --all --manifest-path $(RUSTSDK)
	cargo fmt --manifest-path $(EXAMPLE)
	cargo fmt --all --manifest-path $(DEPT)

## Installs the executors where a logical `runtime` name resolves (ADR-0046 §4).
##
## `~/.anvil/executors/<runtime>/`, or `$ANVIL_HOME/executors/` — one lever,
## not a search path. Each folder is the executor plus its `executor.json`,
## which is what lets a front end launch a runtime it knows nothing about:
## the manifest says which flag takes the code.
##
## The WASM bridge has to be built first; Python's is a script and is copied
## with the modules it needs beside it.
##
## `$$HOME`, expanded by the shell and not by make. On Windows, GnuWin32 make
## synthesises `$(HOME)` as `C:\Users\…` while the shell it then runs — Git's
## `sh` — reads `\U` as an escape, so the path arrives as `C:UsersQuickemu` and
## the copy fails on a directory nobody asked for. Measured on Windows 11, with
## exactly that path in the error. The shell's own `$HOME` is `/c/Users/…` and
## names the same directory `os.homedir()` gives the editor.
##
## Python's `paso_pb2*.py` are generated and gitignored, so a fresh clone does
## not have them: they are generated here when missing or older than
## `paso.proto`. Without `grpc_tools` to generate them the Python executor is
## not installed and the recipe says so — a WASM-only bench does not need
## Python, and the editor's lookup of `runtime: python` then fails naming the
## folder it looked in (ADR-0046, consequence g). Found on CI, whose clean
## checkout was the first machine without stubs left over from a manual run.
ANVIL_HOME ?= $$HOME/.anvil
EXEC_DIR    = $(ANVIL_HOME)/executors
# Windows ships `python`, not `python3`.
PYTHON     ?= $(if $(filter Windows_NT,$(OS)),python,python3)
PROTO       = crates/modelo/paso.proto
PY_DIR      = executors/python
install-executors:
	@mkdir -p "$(EXEC_DIR)/wasm"
	@if [ -x executors/wasm/target/release/anvil-exec-wasm$(EXE) ]; then \
		cp executors/wasm/target/release/anvil-exec-wasm$(EXE) "$(EXEC_DIR)/wasm/"; \
	elif [ -x executors/wasm/target/debug/anvil-exec-wasm$(EXE) ]; then \
		cp executors/wasm/target/debug/anvil-exec-wasm$(EXE) "$(EXEC_DIR)/wasm/"; \
	else \
		echo "no bridge built: run 'make build' or 'make release' first" >&2; exit 1; \
	fi
	@cp executors/wasm/executor.json "$(EXEC_DIR)/wasm/"
	@if [ ! -f $(PY_DIR)/paso_pb2.py ] || [ ! -f $(PY_DIR)/paso_pb2_grpc.py ] \
	    || [ $(PROTO) -nt $(PY_DIR)/paso_pb2.py ]; then \
		if $(PYTHON) -c "import grpc_tools" 2>/dev/null; then \
			$(PYTHON) -m grpc_tools.protoc -I crates/modelo \
			    --python_out=$(PY_DIR) --grpc_python_out=$(PY_DIR) $(PROTO) || exit 1; \
		else \
			echo "python executor NOT installed: its stubs are missing or older than $(PROTO)," >&2; \
			echo "  and '$(PYTHON) -m grpc_tools.protoc' is not available to generate them." >&2; \
			echo "  Fix: $(PYTHON) -m pip install grpcio-tools, then make install-executors" >&2; \
			echo "executors installed → $(EXEC_DIR) (wasm only)"; \
			exit 0; \
		fi; \
	fi; \
	mkdir -p "$(EXEC_DIR)/python" && \
	cp $(PY_DIR)/executor.json $(PY_DIR)/anvil-exec-python $(PY_DIR)/server.py \
	    $(PY_DIR)/paso_pb2.py $(PY_DIR)/paso_pb2_grpc.py "$(EXEC_DIR)/python/" && \
	cp -r $(PY_DIR)/anvil_step "$(EXEC_DIR)/python/" && \
	chmod +x "$(EXEC_DIR)/python/anvil-exec-python" && \
	echo "executors installed → $(EXEC_DIR)"

## Smoke: runs the basic example with the freshly built binary.
run: build
	$(ANVIL_DEBUG) ejemplos/basica.yseq

clean:
	cargo clean
	cargo clean --manifest-path $(HOST)
	cargo clean --manifest-path $(BRIDGE)
	cargo clean --manifest-path $(RUSTSDK)
	cargo clean --manifest-path $(EXAMPLE)
	cargo clean --manifest-path $(DEPT)

help:
	@grep -E '^##|^[a-z-]+:' $(MAKEFILE_LIST) | sed 's/^## /  /; s/:.*//'