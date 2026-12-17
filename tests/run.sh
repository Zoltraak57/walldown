#!/bin/sh
# Offline test suite for walldown. Runs the script against stub tools on PATH.
set -u

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN="$ROOT/walldown"
ORIG_PATH=$PATH
TMPBASE=$(mktemp -d "${TMPDIR:-/tmp}/walldown-test.XXXXXX")
trap 'rm -rf "$TMPBASE"' EXIT
TEST_NUM=0
FAILED=0

fail() {
	printf 'FAIL: %s\n' "$*" >&2
	exit 1
}

setup_sandbox() {
	SANDBOX=$(mktemp -d "$TMPBASE/sandbox.XXXXXX")
	STUB_DIR="$SANDBOX/stub"
	mkdir -p "$STUB_DIR" "$SANDBOX/home" "$SANDBOX/config" "$SANDBOX/data" \
		"$SANDBOX/cache" "$SANDBOX/bin" "$SANDBOX/empty"
	export STUB_DIR
	export HOME="$SANDBOX/home"
	export XDG_CONFIG_HOME="$SANDBOX/config"
	export XDG_DATA_HOME="$SANDBOX/data"
	export XDG_CACHE_HOME="$SANDBOX/cache"
	unset WALLDOWN_DIR WALLDOWN_PAGES WALLDOWN_SORTING WALLDOWN_ORDER \
		WALLDOWN_ATLEAST WALLDOWN_RESOLUTIONS WALLDOWN_RATIOS \
		WALLDOWN_COLORS WALLDOWN_CATEGORIES WALLDOWN_PURITY \
		WALLDOWN_API_KEY WALLDOWN_THUMB_QUALITY WALLDOWN_CACHE_DIR \
		WALLDOWN_CONFIG STUB_HTTP_CODE STUB_FZF_SELECT STUB_FZF_QUERY \
		STUB_FAIL_URL
	export PATH="$ROOT/tests/stubs:$ORIG_PATH"
}

run_bin() {
	OUT=$("$BIN" "$@" </dev/null 2>"$SANDBOX/stderr")
	STATUS=$?
	ERR=$(/bin/cat "$SANDBOX/stderr" 2>/dev/null || true)
}

assert_status() {
	[ "$STATUS" -eq "$1" ] || fail "expected status $1, got $STATUS (out=$OUT err=$ERR)"
}

assert_contains() {
	case "$1" in
	*"$2"*) ;;
	*) fail "expected to contain '$2', got '$1'" ;;
	esac
}

assert_not_contains() {
	case "$1" in
	*"$2"*) fail "expected not to contain '$2', got '$1'" ;;
	esac
}

assert_eq() {
	[ "$1" = "$2" ] || fail "expected '$2', got '$1'"
}

assert_exists() {
	[ -e "$1" ] || fail "expected to exist: $1"
}

assert_not_exists() {
	[ ! -e "$1" ] || fail "expected not to exist: $1"
}

run_test() {
	_name=$1
	TEST_NUM=$((TEST_NUM + 1))
	if ( set -e; setup_sandbox; "$_name" ) >"$TMPBASE/test.out" 2>"$TMPBASE/test.err"; then
		printf 'ok %d - %s\n' "$TEST_NUM" "$_name"
	else
		printf 'not ok %d - %s\n' "$TEST_NUM" "$_name"
		sed 's/^/#   /' "$TMPBASE/test.out" "$TMPBASE/test.err" >&2
		FAILED=$((FAILED + 1))
	fi
}

# ---------------------------------------------------------------------------
# Task 1: CLI, validation, dependency check
# ---------------------------------------------------------------------------

test_help() {
	run_bin --help
	assert_status 0
	assert_contains "$OUT" "Usage:"
	assert_contains "$OUT" "--pages"
}

test_version() {
	run_bin --version
	assert_status 0
	assert_eq "$OUT" "walldown 0.1.0"
}

test_unknown_opt() {
	run_bin --bogus
	assert_status 1
	assert_contains "$ERR" "--bogus"
}

test_missing_opt_value() {
	run_bin --pages
	assert_status 1
	assert_contains "$ERR" "--pages"
}

test_invalid_values() {
	for args in "--pages 0" "--pages abc" "--sorting nope" "--order sideways" \
		"--purity 12" "--categories 1a1" "--atleast 1920" \
		"--thumb-quality huge" "--colors xyz"; do
		# shellcheck disable=SC2086
		run_bin $args cats
		assert_status 1
		[ -n "$ERR" ] || fail "expected error message for: $args"
	done
}

test_missing_dep() {
	PATH="$SANDBOX/empty"
	export PATH
	run_bin cats
	assert_status 1
	assert_contains "$ERR" "curl"

	PATH="$ORIG_PATH"
	mkdir -p "$SANDBOX/only1" "$SANDBOX/only2"
	printf '#!/bin/sh\nexit 0\n' > "$SANDBOX/only1/curl"
	chmod +x "$SANDBOX/only1/curl"
	PATH="$SANDBOX/only1"
	export PATH
	run_bin cats
	assert_status 1
	assert_contains "$ERR" "jq"

	PATH="$ORIG_PATH"
	cp "$SANDBOX/only1/curl" "$SANDBOX/only2/curl"
	cp "$SANDBOX/only1/curl" "$SANDBOX/only2/jq"
	PATH="$SANDBOX/only2"
	export PATH
	run_bin cats
	assert_status 1
	assert_contains "$ERR" "fzf"
}

# ---------------------------------------------------------------------------

for t in test_help test_version test_unknown_opt test_missing_opt_value \
	test_invalid_values test_missing_dep; do
	run_test "$t"
done

printf '\n%d tests, %d failed\n' "$TEST_NUM" "$FAILED"
[ "$FAILED" -eq 0 ]
