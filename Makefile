BIN      ?= d-man
PREFIX   ?= $(HOME)/code/bin
DEST     := $(PREFIX)/$(BIN)

# Build metadata injected into internal/buildinfo at link time. Every git
# command falls back to an empty value outside a checkout, so a build from
# `git archive` output still links.
BUILDINFO_PKG := github.com/mad01/d-man/internal/buildinfo
GIT_COMMIT    := $(shell git rev-parse --short HEAD 2>/dev/null || echo "dev")
GIT_SHA       := $(shell git rev-parse HEAD 2>/dev/null)
GIT_TAG       := $(shell git describe --tags --match 'v*' --abbrev=0 2>/dev/null)
BUILD_TIME    := $(shell date -u +%Y-%m-%dT%H:%M:%SZ)

BUILDINFO_LDFLAGS := -X $(BUILDINFO_PKG).Version=$(GIT_COMMIT) \
                     -X $(BUILDINFO_PKG).Commit=$(GIT_SHA) \
                     -X $(BUILDINFO_PKG).Tag=$(GIT_TAG) \
                     -X $(BUILDINFO_PKG).BuildTime=$(BUILD_TIME)

.PHONY: build install resign clean test test-js tidy fmt lint llms check

build:
	go build -ldflags "$(BUILDINFO_LDFLAGS)" -o $(BIN) ./cmd/d-man

install: build
	mkdir -p $(PREFIX)
	cp $(BIN) $(DEST)
	$(MAKE) resign BIN=$(DEST)

resign:
	@if [ "$$(uname)" = "Darwin" ]; then \
		xattr -c $(BIN); \
		if security find-identity -v -p codesigning 2>/dev/null | grep -q "mad01 Local Signing"; then \
			codesign --force --sign "mad01 Local Signing" -i com.mad01.$(notdir $(BIN)) $(BIN); \
		else \
			codesign --force --sign - $(BIN); \
		fi; \
	fi

test:
	go test ./...
	$(MAKE) test-js

# The block page's arcade kit runs under node's test runner. Build and install
# never need node, so a machine without it skips these tests.
test-js:
	@if command -v node >/dev/null 2>&1; then \
		node --test internal/blockpage/*.test.mjs; \
	else \
		echo "d-man: node not found, skipping the arcade kit tests"; \
	fi

tidy:
	go mod tidy

fmt:
	golines -m 100 --base-formatter=gofumpt --no-reformat-tags -w .

lint:
	golangci-lint run ./...

clean:
	rm -f $(BIN)

# The docs index covers what it must and links to files that exist. CI runs
# the same target.
llms:
	./.github/scripts/llms-check.sh

# The gate: a change is done when this passes after the last edit.
check: build test lint llms
