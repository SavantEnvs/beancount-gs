#!/usr/bin/env bash
#
# mayhem/test.sh — RUN upstream's own Go unit tests (compiled by mayhem/build.sh with normal flags):
# known-answer tests for the bank CSV parsers, skill-package validation, transaction text building.
# Pass/fail counts come from the test binaries' `-test.v` output; zero passes is a failure.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${SRC:=/mayhem}"
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

TESTS="$SRC/mayhem-build/tests"
[ -x "$TESTS/ledger.test" ] && [ -x "$TESTS/agent.test" ] || { echo "test binaries missing: run mayhem/build.sh" >&2; emit_ctrf go-test 0 1; exit 1; }

out=$(
  (cd "$SRC/apps/api/internal/ledger" && "$TESTS/ledger.test" -test.v \
     -test.run '^(TestParseAlipayCSV|TestParseWechatCSV|TestParseIcbcCSV|TestParseAbcCSV|TestSuggestImportAccount)$' 2>&1)
  (cd "$SRC/apps/api/internal/agent" && "$TESTS/agent.test" -test.v -test.run '^TestPackageValidation$' 2>&1)
)
echo "$out"
passed=$(grep -c '^--- PASS' <<<"$out")
failed=$(grep -c '^--- FAIL' <<<"$out")
skipped=$(grep -c '^--- SKIP' <<<"$out")
# 6 named tests are expected; anything fewer passing is a failure (guards against a neutered runner).
expected=6
if [ "$passed" -lt "$expected" ] && [ "$failed" -eq 0 ]; then failed=$(( expected - passed )); fi
emit_ctrf go-test "$passed" "$failed" "$skipped"
