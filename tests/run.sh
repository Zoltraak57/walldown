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
# Task 2: search, pagination, precedence, fzf rows
# ---------------------------------------------------------------------------

use_fixture_page() {
	cp "$ROOT/tests/fixtures/$2" "$STUB_DIR/page.$1.json"
}

use_default_pages() {
	use_fixture_page 1 page1.json
	use_fixture_page 2 page2.json
}

count_search_calls() {
	if [ -f "$STUB_DIR/curl.log" ]; then
		grep -c -- ' -w ' "$STUB_DIR/curl.log" || true
	else
		printf '0\n'
	fi
}

curl_cfg() {
	[ -f "$STUB_DIR/curl.cfg" ] || fail "curl.cfg missing"
	cat "$STUB_DIR/curl.cfg"
}

test_query_encoding() {
	run_bin "nature wallpaper"
	assert_status 0
	assert_contains "$(curl_cfg)" 'data-urlencode = "q=nature wallpaper"'
}

test_query_special_chars() {
	run_bin -- 'a"b\c&d'
	assert_status 0
	assert_contains "$(curl_cfg)" 'data-urlencode = "q=a\"b\\c&d"'
}

test_dash_query_after_dd() {
	run_bin -- -cats
	assert_status 0
	assert_contains "$(curl_cfg)" 'data-urlencode = "q=-cats"'
}

test_precedence() {
	printf 'WALLDOWN_SORTING=views\n' > "$XDG_CONFIG_HOME/walldownrc"
	run_bin cats
	assert_status 0
	assert_contains "$(curl_cfg)" 'sorting=views'

	rm -f "$STUB_DIR/curl.cfg" "$STUB_DIR/curl.log" "$STUB_DIR/curl.stdin"
	WALLDOWN_SORTING=favorites
	export WALLDOWN_SORTING
	run_bin cats
	assert_status 0
	assert_contains "$(curl_cfg)" 'sorting=favorites'
	assert_not_contains "$(curl_cfg)" 'sorting=views'

	rm -f "$STUB_DIR/curl.cfg" "$STUB_DIR/curl.log" "$STUB_DIR/curl.stdin"
	run_bin -s toplist cats
	assert_status 0
	assert_contains "$(curl_cfg)" 'sorting=toplist'
}

test_apikey_stdin_safe() {
	printf "WALLDOWN_API_KEY='se\"cr\\\\et'\n" > "$XDG_CONFIG_HOME/walldownrc"
	run_bin cats
	assert_status 0
	assert_contains "$(curl_cfg)" 'data-urlencode = "apikey=se\"cr\\et"'
	argv=$(cat "$STUB_DIR/curl.log")
	assert_not_contains "$argv" 'apikey'
	assert_not_contains "$argv" 'se"cr'
	assert_not_contains "$OUT$ERR" 'se"cr'
	assert_not_contains "$OUT$ERR" 'apikey'
}

test_filters_sent() {
	use_fixture_page 1 page1.json
	run_bin -n 1 --atleast 2560x1440 --resolutions 1920x1080,2560x1440 \
		--ratios 16x9,16x10 --colors 660000,ff00aa --categories 101 \
		--purity 110 --order asc -s views cats
	assert_status 0
	cfg=$(curl_cfg)
	for pat in 'categories=101' 'purity=110' 'sorting=views' 'order=asc' \
		'atleast=2560x1440' 'resolutions=1920x1080,2560x1440' \
		'ratios=16x9,16x10' 'colors=660000,ff00aa'; do
		assert_contains "$cfg" "$pat"
	done

	rm -f "$STUB_DIR/curl.cfg" "$STUB_DIR/curl.log" "$STUB_DIR/curl.stdin"
	use_fixture_page 1 page1.json
	run_bin -n 1 cats
	assert_status 0
	cfg=$(curl_cfg)
	assert_not_contains "$cfg" 'resolutions='
	assert_not_contains "$cfg" 'ratios='
	assert_not_contains "$cfg" 'colors='
	assert_not_contains "$cfg" 'apikey='
}

test_pagination_default() {
	use_default_pages
	run_bin -n 2 cats
	assert_status 0
	assert_eq "$(count_search_calls)" 2
	cfg=$(curl_cfg)
	assert_contains "$cfg" 'data-urlencode = "page=1"'
	assert_contains "$cfg" 'data-urlencode = "page=2"'
}

test_pagination_stop() {
	sed 's/"last_page": 2/"last_page": 1/' "$ROOT/tests/fixtures/page1.json" > "$STUB_DIR/page.1.json"
	run_bin -n 4 cats
	assert_status 0
	assert_eq "$(count_search_calls)" 1
}

test_empty_page2_stops() {
	sed 's/"last_page": 2/"last_page": 5/' "$ROOT/tests/fixtures/page1.json" > "$STUB_DIR/page.1.json"
	use_fixture_page 2 empty.json
	run_bin -n 4 cats
	assert_status 0
	assert_eq "$(count_search_calls)" 2
	assert_contains "$(cat "$STUB_DIR/fzf.stdin")" 'zxqkdy'
}

test_api_error() {
	use_fixture_page 1 error.json
	STUB_HTTP_CODE=400
	export STUB_HTTP_CODE
	run_bin cats
	assert_status 1
	assert_contains "$ERR" "Invalid API key"
}

test_auth_hint() {
	printf '{"error":"Forbidden"}\n' > "$STUB_DIR/page.1.json"
	STUB_HTTP_CODE=403
	export STUB_HTTP_CODE
	run_bin cats
	assert_status 1
	assert_contains "$ERR" "API key"
}

test_no_results() {
	run_bin cats
	assert_status 0
	assert_contains "$ERR" "No wallpapers found"
	assert_not_exists "$STUB_DIR/fzf.log"
}

test_fzf_rows() {
	use_default_pages
	STUB_FZF_SELECT=zxqkdy
	export STUB_FZF_SELECT
	run_bin cats
	assert_status 0
	line=$(grep '^zxqkdy' "$STUB_DIR/fzf.stdin")
	[ -n "$line" ] || fail "zxqkdy row missing from fzf.stdin"
	assert_eq "$(printf '%s\n' "$line" | awk -F '\t' '{print NF}')" 8
	assert_eq "$(printf '%s\n' "$line" | cut -f2)" "1920x1280"
	assert_eq "$(printf '%s\n' "$line" | cut -f5)" "1.0M"
	assert_eq "$(printf '%s\n' "$line" | cut -f6)" "zxqkdy.jpg"
	assert_eq "$(printf '%s\n' "$line" | cut -f8)" "https://w.wallhaven.cc/full/zx/wallhaven-zxqkdy.jpg"
	fzfargs=$(cat "$STUB_DIR/fzf.log")
	assert_contains "$fzfargs" "--multi"
	assert_contains "$fzfargs" "--with-nth 1..5"
	assert_contains "$fzfargs" "--delimiter"
}

test_fzf_cancel() {
	use_fixture_page 1 page1.json
	run_bin -n 1 cats
	assert_status 0
	assert_eq "$(wc -l < "$STUB_DIR/curl.log" | tr -d ' ')" 1
}

# ---------------------------------------------------------------------------

for t in test_help test_version test_unknown_opt test_missing_opt_value \
	test_invalid_values test_missing_dep \
	test_query_encoding test_query_special_chars test_dash_query_after_dd \
	test_precedence test_apikey_stdin_safe test_filters_sent \
	test_pagination_default test_pagination_stop test_empty_page2_stops \
	test_api_error test_auth_hint test_no_results test_fzf_rows test_fzf_cancel; do
	run_test "$t"
done

printf '\n%d tests, %d failed\n' "$TEST_NUM" "$FAILED"
[ "$FAILED" -eq 0 ]
