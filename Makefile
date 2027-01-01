# Estate gates. The `justfile` remains the development command runner; these
# targets give the same names as the other estate repositories and run what CI
# runs.
.PHONY: help all check-fmt lint test spelling markdownlint nixie owned-markdown yamllint actionlint

CARGO ?= cargo
WHITAKER ?= whitaker
# Every uv call goes through the vendored helper, which cleans the environment,
# uses the global uv cache, runs offline first and goes online at most once. See
# https://github.com/leynos/shared-actions/tree/main/uv_gate for the contract.
UV_GATE ?= python3 scripts/uv_gate.py
UV ?= uv
# The helper finds uv on PATH, so a caller's UV=/path/to/uv is honoured by putting
# that uv's directory first on PATH for every recipe.
export PATH := $(if $(findstring /,$(UV)),$(patsubst %/,%,$(dir $(UV))):)$(PATH)
MDLINT ?= $(shell command -v markdownlint-cli2 2>/dev/null || printf '%s' "$$HOME/.bun/bin/markdownlint-cli2")
NIXIE ?= nixie
TYPOS_CONFIG_BUILDER_VERSION ?= v0.1.3
TYPOS_CONFIG_BUILDER = uv tool run --python 3.14 --from \
	'git+https://github.com/leynos/typos-config-builder.git@$(TYPOS_CONFIG_BUILDER_VERSION)' \
	typos-config-builder

# The Markdown this repository maintains. The rest follows upstream
# (`eqtylab/cupcake`) and is not rewritten, so that merges stay clean.
OWNED_MARKDOWN = AGENTS.md docs/contents.md docs/users-guide.md \
	docs/developers-guide.md docs/documentation-style-guide.md

all: check-fmt lint test markdownlint ## Run every gate

# The linters skip a path that does not exist, so a renamed or deleted document
# would silently leave the checks. Fail instead.
owned-markdown: ## Check that every document in OWNED_MARKDOWN exists
	@for file in $(OWNED_MARKDOWN); do \
		test -f "$$file" || { echo "OWNED_MARKDOWN names a missing file: $$file" >&2; exit 1; }; \
	done

check-fmt: ## Verify Rust formatting
	$(CARGO) fmt --all -- --check

lint: yamllint actionlint ## Run Clippy and the Whitaker suite with warnings denied
	$(CARGO) clippy --all-targets --all-features -- -D warnings
	env -u RUSTFLAGS -u CARGO_ENCODED_RUSTFLAGS -u CARGO_PROFILE_DEV_CODEGEN_BACKEND \
		-u CARGO_BUILD_TARGET -u CFLAGS -u LDFLAGS DYLINT_RUSTFLAGS="-D warnings" \
		$(WHITAKER) --all -- --workspace --all-targets --all-features

test: ## Run the unit tests and doctests, as CI does (needs opa)
	$(CARGO) test --lib --bins
	$(CARGO) test --doc -j 1 -- --test-threads=1

spelling: ## Enforce en-GB-oxendict spelling in the documents we maintain
	$(TYPOS_CONFIG_BUILDER) gate --repository .

markdownlint: owned-markdown spelling ## Lint the documents we maintain and enforce spelling
	$(MDLINT) $(OWNED_MARKDOWN)

nixie: owned-markdown ## Validate Mermaid diagrams in the documents we maintain
	$(NIXIE) --no-sandbox $(OWNED_MARKDOWN)

help: ## Show the available targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | \
	awk 'BEGIN {FS = ":.*?## "}; {printf "%-14s %s\n", $$1, $$2}'

YAMLLINT ?= yamllint
ACTIONLINT ?= actionlint

# yamllint reads `.yamllint.yml`, which extends `.yamllint-estate.yml`, and
# resolves that path against the working directory, so it runs from the root.
yamllint: ## Lint every tracked YAML file strictly
	git ls-files --cached -- '*.yml' '*.yaml' >/dev/null
	git ls-files -z '*.yml' '*.yaml' | xargs -0 -r $(YAMLLINT) --strict --

actionlint: ## Lint the GitHub Actions workflows, including their shell scripts
	$(ACTIONLINT)
