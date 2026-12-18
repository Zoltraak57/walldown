#!/bin/sh
# Install walldown for the current user. Safe to re-run.
# Copyright (C) 2026 Zola Maulana
# License: GNU General Public License v3.0 (see LICENSE)
set -eu

__url=${WALLDOWN_URL:-https://raw.githubusercontent.com/Zoltraak57/walldown/main/walldown}
__prefix=${PREFIX:-${HOME:?HOME is not set}/.local}
__bin_dir=${WALLDOWN_INSTALL_DIR:-${BINDIR:-$__prefix/bin}}
if [ -n "${DESTDIR:-}" ]; then
	__bin_dir="$DESTDIR$__bin_dir"
fi
__target=$__bin_dir/walldown
__tmpdir=
__staging=

die() {
	printf 'install.sh: %s\n' "$1" >&2
	exit 1
}

cleanup() {
	if [ -n "$__tmpdir" ]; then
		rm -rf "$__tmpdir" || true
	fi
	if [ -n "$__staging" ]; then
		rm -f "$__staging" || true
	fi
	return 0
}
trap cleanup 0 1 2 15

command -v curl >/dev/null 2>&1 || die "curl is required"

__tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/walldown-install.XXXXXX") ||
	die "cannot create a temporary directory"
__download=$__tmpdir/walldown

if ! curl -fsSL --retry 2 --connect-timeout 20 "$__url" -o "$__download"; then
	die "failed to download walldown from $__url"
fi
[ -s "$__download" ] || die "downloaded file is empty"
sh -n "$__download" || die "downloaded file is not a valid shell script"

mkdir -p "$__bin_dir" 2>/dev/null || die "cannot create $__bin_dir"
__staging=$__bin_dir/.walldown.$$
cp "$__download" "$__staging" || die "cannot write to $__bin_dir"
chmod 755 "$__staging" || die "cannot chmod $__staging"
mv -f "$__staging" "$__target" || die "cannot install to $__target"
__staging=

printf 'Installed walldown to %s\n' "$__target" >&2
case ":${PATH:-}:" in
*":$__bin_dir:"*) ;;
*)
	printf 'Add %s to PATH, for example:\n' "$__bin_dir" >&2
	printf '  export PATH="%s:$PATH"\n' "$__bin_dir" >&2
	;;
esac
