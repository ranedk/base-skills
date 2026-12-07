#!/usr/bin/env bash
# Tests for bin/skills. Each test runs with a temporary HOME and project.
set -u

REPO=$(cd "$(dirname "$0")/.." && pwd -P)
SKILLS=$REPO/bin/skills
fails=0

fail() { echo "  FAIL: $*"; fails=$((fails + 1)); }

setup() {
	tmp=$(mktemp -d)
	export HOME=$tmp/home
	mkdir -p "$HOME"
	proj=$tmp/proj
	mkdir -p "$proj"
	cd "$proj" || exit 1
	git init -q .
	git -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
}

teardown() { cd / && rm -rf "$tmp"; }

run() { "$SKILLS" "$@" >"$tmp/out" 2>&1; }

profile_skills() { jq -r --arg p "$1" '.profiles[$p][]' "$REPO/skills.json"; }

t() { echo "$1"; setup; "$2"; teardown; }

test_link_project() {
	run link go postgres || fail "link failed: $(cat "$tmp/out")"
	for s in $(profile_skills go) $(profile_skills postgres); do
		for d in .claude/skills .agents/skills; do
			[ "$(readlink "$d/$s")" = "$REPO/skills/$s" ] || fail "$d/$s is not a link into the repo"
		done
	done
	n=$(ls .claude/skills | wc -l | tr -d ' ')
	[ "$n" = 4 ] || fail "expected 4 project skills, got $n"
	[ -z "$(git status --porcelain)" ] || fail "git status not clean: $(git status --porcelain)"
}

test_link_twice() {
	run link go
	before=$(ls -l .claude/skills .agents/skills; cat .git/info/exclude .claude/agent-skills-profiles)
	run link go || fail "second link failed"
	grep -q 'nothing to change' "$tmp/out" || fail "second link changed something: $(cat "$tmp/out")"
	after=$(ls -l .claude/skills .agents/skills; cat .git/info/exclude .claude/agent-skills-profiles)
	[ "$before" = "$after" ] || fail "state changed on second link"
}

test_clash_changes_nothing() {
	mkdir -p .agents/skills/r-go-safety
	if run link go; then fail "link succeeded over a real folder"; fi
	grep -q '.agents/skills/r-go-safety' "$tmp/out" || fail "error does not name the path: $(cat "$tmp/out")"
	[ ! -e .claude/skills/r-go-concurrency ] || fail "link changed files before failing"
	[ ! -e .claude/agent-skills-profiles ] || fail "link wrote state before failing"
}

test_unlink_keeps_others() {
	run link go postgres
	run unlink go || fail "unlink failed: $(cat "$tmp/out")"
	for s in $(profile_skills go); do
		[ ! -e ".claude/skills/$s" ] && [ ! -L ".claude/skills/$s" ] || fail "$s still linked"
	done
	[ -L .claude/skills/r-go-postgres ] || fail "postgres skill was removed"
	grep -qx postgres .claude/agent-skills-profiles || fail "postgres missing from state"
	! grep -qx go .claude/agent-skills-profiles || fail "go still in state"
	grep -q '/.claude/skills/r-go-postgres' .git/info/exclude || fail "postgres link not excluded"
	! grep -q 'r-go-safety' .git/info/exclude || fail "exclude still lists removed skill"
	run unlink postgres
	[ ! -e .claude/agent-skills-profiles ] || fail "state file left after last unlink"
	! grep -q 'agent-skills' .git/info/exclude || fail "exclude block left after last unlink"
	[ -z "$(git status --porcelain)" ] || fail "git status not clean"
}

test_unlink_refuses_foreign() {
	run link go
	rm .agents/skills/r-go-safety
	mkdir .agents/skills/r-go-safety
	if run unlink go; then fail "unlink removed a folder it did not create"; fi
	[ -d .agents/skills/r-go-safety ] || fail "foreign folder removed"
	[ -L .claude/skills/r-go-concurrency ] || fail "unlink changed files before failing"
}

test_copy() {
	run link sqlite --copy || fail "copy link failed: $(cat "$tmp/out")"
	[ -d .claude/skills/r-go-sqlite ] && [ ! -L .claude/skills/r-go-sqlite ] || fail "not a real folder"
	git status --porcelain | grep -q '.claude/' || fail "copies should show in git status"
	run link sqlite --copy && grep -q 'nothing to change' "$tmp/out" || fail "second copy link changed something"
	echo edit >>.claude/skills/r-go-sqlite/SKILL.md
	if run unlink sqlite; then fail "unlink removed an edited copy"; fi
	grep -q 'changed after linking' "$tmp/out" || fail "wrong error: $(cat "$tmp/out")"
	git -C "$proj" checkout -q -- . 2>/dev/null
	cp "$REPO/skills/r-go-sqlite/SKILL.md" .claude/skills/r-go-sqlite/SKILL.md
	run unlink sqlite || fail "unlink of unchanged copy failed: $(cat "$tmp/out")"
	[ ! -e .claude/skills/r-go-sqlite ] || fail "copy not removed"
}

test_global() {
	run link core --global || fail "global link failed: $(cat "$tmp/out")"
	n=$(ls "$HOME/.claude/skills" | wc -l | tr -d ' ')
	[ "$n" = "$(profile_skills core | wc -l | tr -d ' ')" ] || fail "expected all core skills globally, got $n"
	[ -L "$HOME/.agents/skills/r-go-testing" ] || fail "Codex global link missing"
	[ ! -e .claude ] || fail "global link wrote into the project"
	run list || fail "list failed"
	grep -q 'r-go-testing' "$tmp/out" || fail "list does not show global skills"
	run unlink core --global || fail "global unlink failed"
	[ -z "$(ls -A "$HOME/.claude/skills")" ] || fail "global skills left"
}

test_unknown_profile() {
	if run link nosuch; then fail "unknown profile accepted"; fi
	[ ! -e .claude ] || fail "unknown profile changed files"
}

test_outside_git() {
	rm -rf .git
	run link sqlite || fail "link outside git failed: $(cat "$tmp/out")"
	[ -L .claude/skills/r-go-sqlite ] || fail "not linked outside git"
}

test_symlinked_script() {
	mkdir -p "$tmp/bin"
	ln -s "$SKILLS" "$tmp/bin/skills"
	"$tmp/bin/skills" link sqlite >"$tmp/out" 2>&1 || fail "symlinked script failed: $(cat "$tmp/out")"
	[ "$(readlink .claude/skills/r-go-sqlite)" = "$REPO/skills/r-go-sqlite" ] || fail "wrong target through symlinked script"
}

test_moved_repo() {
	old=$tmp/old-agent-skills
	mkdir -p .claude/skills .agents/skills
	for d in .claude/skills .agents/skills; do ln -s "$old/skills/r-go-sqlite" "$d/r-go-sqlite"; done
	echo sqlite >.claude/agent-skills-profiles
	run list || fail "list failed"
	grep -q 'r-go-sqlite.*moved/moved' "$tmp/out" || fail "list does not show moved links: $(cat "$tmp/out")"
	run link sqlite || fail "link over moved links failed: $(cat "$tmp/out")"
	[ "$(readlink .claude/skills/r-go-sqlite)" = "$REPO/skills/r-go-sqlite" ] || fail "moved link not re-pointed"
	for d in .claude/skills .agents/skills; do rm "$d/r-go-sqlite"; ln -s "$old/skills/r-go-sqlite" "$d/r-go-sqlite"; done
	run unlink sqlite || fail "unlink of moved links failed: $(cat "$tmp/out")"
	[ ! -L .agents/skills/r-go-sqlite ] || fail "moved link not removed"
}

test_other_link_is_foreign() {
	mkdir -p "$tmp/elsewhere/skills/r-go-sqlite" .claude/skills
	ln -s "$tmp/elsewhere/skills/r-go-sqlite" .claude/skills/r-go-sqlite
	if run link sqlite; then fail "link replaced a symlink into a folder that is not agent-skills"; fi
	[ "$(readlink .claude/skills/r-go-sqlite)" = "$tmp/elsewhere/skills/r-go-sqlite" ] || fail "foreign link changed"
}

t "link: project links for both agents, git stays clean" test_link_project
t "link: second run changes nothing" test_link_twice
t "link: stops on a real folder and changes nothing" test_clash_changes_nothing
t "unlink: removes one profile, keeps the rest" test_unlink_keeps_others
t "unlink: refuses a folder it did not create" test_unlink_refuses_foreign
t "link --copy: real folders, edited copies are kept" test_copy
t "link --global: core in the home folder" test_global
t "link: unknown profile changes nothing" test_unknown_profile
t "link: works outside a git repo" test_outside_git
t "link: works through a symlink to the script" test_symlinked_script
t "link/unlink: repair and remove links left by a moved repo" test_moved_repo
t "link: a symlink into another folder stays untouched" test_other_link_is_foreign

if [ "$fails" = 0 ]; then echo "all tests passed"; else echo "$fails failure(s)"; exit 1; fi
