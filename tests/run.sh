#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/hello-rules.XXXXXX")
trap 'rm -f "$work/rules"; rmdir "$work"' EXIT
"${CC:-cc}" -std=c11 -O2 -Wall -Wextra -Werror -IHeaders tests/rules.c -o "$work/rules"
"$work/rules"
sh -n build.sh
python3 tests/contract.py "$@"
