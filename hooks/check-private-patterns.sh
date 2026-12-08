#!/usr/bin/env bash
# Fails when a file it is given (staged text files, or the commit message file at the
# commit-msg stage), or the name and email git will commit with, matches a private pattern.
# Patterns come from two files: .git/info/private-patterns for this clone, and
# ${XDG_DATA_HOME:-~/.local/share}/private-patterns shared by every repo on the machine.
# Neither is inside a working tree, so the patterns are never committed. Each holds one
# extended regex per line, matched case-insensitively, with # starting a comment.
set -uo pipefail

# Each file is read on its own, so a file without a final newline cannot fuse its last
# line with the next file's first one.
patterns=""
for f in "$(git rev-parse --git-common-dir)/info/private-patterns" \
	"${XDG_DATA_HOME:-$HOME/.local/share}/private-patterns"; do
	[[ -e $f || -L $f ]] || continue
	# A list that exists but cannot be read must not let commits through unchecked.
	if [[ ! -f $f || ! -r $f ]]; then
		echo "cannot read $f" >&2
		exit 2
	fi
	p=$(tr -d '\r' <"$f" | grep -vE '^[[:space:]]*(#|$)') || continue
	# grep exits 2 on an invalid pattern, which the checks below would read as "no match".
	grep -qiE -e "$p" </dev/null
	if (($? > 1)); then
		echo "invalid pattern in $f" >&2
		exit 2
	fi
	patterns+="${patterns:+$'\n'}$p"
done
[[ -n $patterns ]] || exit 0

status=0
for ident in GIT_AUTHOR_IDENT GIT_COMMITTER_IDENT; do
	# Drop the trailing timestamp and timezone, leaving "Name <email>".
	who=$(git var "$ident" | sed -E 's/ [0-9]+ [-+][0-9]{4}$//')
	if grep -qiE -e "$patterns" <<<"$who"; then
		echo "$ident matches a private pattern: $who"
		status=1
	fi
done
if (($#)) && grep -nHiE -e "$patterns" -- "$@"; then
	status=1
fi
exit "$status"
