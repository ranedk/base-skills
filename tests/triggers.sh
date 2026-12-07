#!/usr/bin/env bash
# Checks that Claude Code loads the right skill for typical requests.
# Each prompt in triggers.tsv runs in a fresh headless session in a temporary
# project with core plus the listed profiles linked. Costs one short Claude
# session per prompt and run. Run by hand after changing skill descriptions.
#
# Usage: tests/triggers.sh [-n runs-per-prompt] [-j parallel] [skill-name]
set -u

REPO=$(cd "$(dirname "$0")/.." && pwd -P)
runs=1 jobs=4 only=
while getopts n:j: o; do
	case $o in
	n) runs=$OPTARG ;;
	j) jobs=$OPTARG ;;
	*) exit 2 ;;
	esac
done
shift $((OPTIND - 1))
only=${1:-}
command -v claude >/dev/null || { echo "claude CLI not found" >&2; exit 2; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# make_project <dir> <profiles>: a small project whose files match the profiles.
make_project() {
	dir=$1 profiles=$2
	mkdir -p "$dir"
	(
		cd "$dir" || exit 1
		git init -q .
		deps=
		case " $profiles " in *" postgres "*) deps="require github.com/jackc/pgx/v5 v5.13.0" ;; esac
		case " $profiles " in *" sqlite "*) deps="require modernc.org/sqlite v1.64.0" ;; esac
		printf 'module example.com/svc\n\ngo 1.25\n\n%s\n' "$deps" >go.mod
		printf 'package main\n\nfunc main() {}\n' >main.go
		case " $profiles " in *" frontend "*)
			mkdir -p web/app/pages
			printf '{"name":"web","private":true,"dependencies":{"nuxt":"^4.0.0","vue":"^3.5.0"}}\n' >web/package.json
			printf '<script setup lang="ts">\n</script>\n\n<template>\n  <main />\n</template>\n' >web/app/pages/orders.vue
			;;
		esac
		"$REPO/bin/skills" link core $profiles >/dev/null
	)
}

# run_one <id> <expected> <profiles> <prompt>: prints "<id> <expected> pass|fail <loaded skills>"
run_one() {
	id=$1 expected=$2 profiles=$3 prompt=$4
	dir=$work/p$id
	make_project "$dir" "$profiles"
	loaded=$(cd "$dir" && timeout 300 claude -p "$prompt" --output-format stream-json --verbose \
		--max-turns 2 --allowedTools Skill 2>/dev/null |
		jq -r 'select(.type=="assistant") | .message.content[]? | select(.type=="tool_use" and .name=="Skill") | .input.skill' |
		paste -sd, -)
	if printf '%s\n' "$loaded" | tr , '\n' | grep -qx "$expected"; then r=pass; else r=fail; fi
	printf '%s\t%s\t%s\t%s\t%s\n' "$id" "$expected" "$r" "${loaded:--}" "$prompt"
}
export -f make_project run_one
export REPO work

i=0
grep -v '^#' "$REPO/tests/triggers.tsv" | while IFS=$'\t' read -r expected profiles prompt; do
	[ -z "$only" ] || [ "$only" = "$expected" ] || continue
	n=0
	while [ "$n" -lt "$runs" ]; do
		i=$((i + 1)) n=$((n + 1))
		printf '%s\0%s\0%s\0%s\0' "$i" "$expected" "$profiles" "$prompt"
	done
done | xargs -0 -n 4 -P "$jobs" bash -c 'run_one "$@"' _ >"$work/results"

sort -n "$work/results" | awk -F'\t' '
	{ total[$2]++; if ($3 == "pass") ok[$2]++; else bad = bad sprintf("  %-20s loaded: %-30s %s\n", $2, $4, $5) }
	END {
		for (s in total) printf "%-20s %d/%d\n", s, ok[s] + 0, total[s] | "sort"
		close("sort")
		if (bad != "") printf "\nMisses:\n%s", bad
	}'
grep -q $'\tfail\t' "$work/results" && exit 1 || exit 0
