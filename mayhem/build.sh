#!/usr/bin/env bash
#
# mayhem/build.sh — build the go-fuzz harnesses as sanitized libFuzzer binaries
# (go-fuzz-build -libfuzzer + clang link) and pre-build the Go test binaries.
#
# Runs inside the commit image as `mayhem` in /mayhem. GOROOT/GOPATH/GOMODCACHE are pinned by
# the Dockerfile ENV (under /opt/toolchains). Air-gapped re-run (SPEC §6.5): modules resolve from
# the in-image file proxy first; the network is only a fallback for the first online build.
#
# The code under test is `internal`/unexported Go, so each harness (mayhem/harnesses/<t>/zz_mayhem_fuzz.go)
# is copied INTO the package it fuzzes for the duration of the build and removed afterwards (trap),
# which keeps the build idempotent and the upstream tree unchanged.
set -euo pipefail

[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
# OSS-Fuzz Go path is ASan-only for the libFuzzer link.
: "${SANITIZER_FLAGS=-fsanitize=address}"
: "${MAYHEM_JOBS:=$(nproc)}"
export CC CXX LIB_FUZZING_ENGINE SANITIZER_FLAGS MAYHEM_JOBS
: "${GO_DEBUG_FLAGS:=-g -gdwarf-3}"

# Go 1.25 emits DWARF 5 by default; 4 is the lowest the Go linker can produce.
export GOEXPERIMENT="${GOEXPERIMENT:-nodwarf5}"
export GOFLAGS="${GOFLAGS:--mod=mod}"
export GOPROXY="${GOPROXY:-file://$(go env GOMODCACHE)/cache/download,https://proxy.golang.org,direct}"

: "${SRC:=/mayhem}"
cd "$SRC"
go version
mkdir -p "$SRC/mayhem-build"

# dwarf3_anchor.c = first CU, DWARF 3 (the Go CUs are DWARF 4/5; see the file). lsan_off.cc = no LeakSanitizer.
ANCHOR_O="$SRC/mayhem-build/dwarf3_anchor.o"
LSAN_O="$SRC/mayhem-build/lsan_off.o"
$CC -g -gdwarf-3 -c "$SRC/mayhem/dwarf3_anchor.c" -o "$ANCHOR_O"
$CXX $SANITIZER_FLAGS -c "$SRC/mayhem/lsan_off.cc" -o "$LSAN_O"

COPIED=()
cleanup() { for f in "${COPIED[@]:-}"; do [ -n "$f" ] && rm -f "$f"; done; }
trap cleanup EXIT

# build_target <target> <module dir> <package dir relative to the module>
build_target() {
  local target="$1" moddir="$2" pkgdir="$3"
  local dst="$SRC/$moddir/$pkgdir/zz_mayhem_fuzz.go"
  echo "=== building $target (go-fuzz-build -libfuzzer) ==="
  cp "$SRC/mayhem/harnesses/$target/zz_mayhem_fuzz.go" "$dst"
  COPIED+=("$dst")
  (
    cd "$SRC/$moddir"
    go get github.com/dvyukov/go-fuzz/go-fuzz-dep
    cd "$pkgdir"
    go-fuzz-build -libfuzzer -o "$SRC/mayhem-build/$target.a"
  )
  rm -f "$dst"
  $CXX $SANITIZER_FLAGS $LIB_FUZZING_ENGINE $GO_DEBUG_FLAGS "$ANCHOR_O" "$LSAN_O" \
      "$SRC/mayhem-build/$target.a" -o "/mayhem/$target"
  nm "/mayhem/$target" | grep ' T LLVMFuzzerInitialize$' >/dev/null \
    || { echo "build.sh: init-ordering shim missing from /mayhem/$target" >&2; exit 1; }
  echo "built /mayhem/$target"
}

build_target import_csv    apps/api internal/ledger
build_target bean_text     apps/api internal/ledger
build_target skill_package apps/api internal/agent
build_target backup_zip   apps/api internal/repository
build_target account_files apps/api internal/repository
build_target ledger_text   apps/api internal/ledger
build_target script        legacy   script

# Test binaries with the project's NORMAL flags (no sanitizers, no harness); test.sh only RUNS them.
echo "=== building test binaries ==="
mkdir -p "$SRC/mayhem-build/tests"
(cd "$SRC/apps/api" && go test -c -o "$SRC/mayhem-build/tests/ledger.test" ./internal/ledger \
                    && go test -c -o "$SRC/mayhem-build/tests/agent.test" ./internal/agent)
echo "build.sh complete"
